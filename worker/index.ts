type Chat = {role: string, content: string}[]
type Env = {
  AI: {run(model: string, input: object): Promise<{choices?: {message: {content: string}}[]}>}
  OPENROUTER_API_KEY?: string
}

const limbs = {
  R6: ["Torso", "Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg"],
  R15: ["LowerTorso", "UpperTorso", "Head", ...["Left", "Right"].flatMap(side =>
    ["UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot"].map(part => side + part))]
}

function reply(status: number, data: unknown) {
  return Response.json(data, {status, headers: {"Cache-Control": "no-store"}})
}

// CFrame.Angles composes X, Y, Z rotations. Opposite unit quaternions
// describe the same pose, including at the -180/180-degree boundary.
function rotation([x, y, z]: number[]) {
  const half = Math.PI / 360
  const [sx, sy, sz] = [x, y, z].map(n => Math.sin(n * half))
  const [cx, cy, cz] = [x, y, z].map(n => Math.cos(n * half))
  return [sx * cy * cz + cx * sy * sz, cx * sy * cz - sx * cy * sz,
    cx * cy * sz + sx * sy * cz, cx * cy * cz - sx * sy * sz]
}

export function validClip(value: any, names: string[], timeline = false) {
  if (!Array.isArray(value?.frames) || value.frames.length < 2 || value.frames.length > (timeline ? 64 : 16)) return false
  let previous = -1
  const rest = [0, 0, 0, 1]
  let first: Map<string, number[]> | undefined
  let moved = false
  for (const frame of value.frames) {
    const time = timeline ? frame?.frame : frame?.t
    if (timeline && !Number.isInteger(time)) return false
    if (!Number.isFinite(time) || time <= previous || time > (timeline ? 300 : 10) || (previous < 0 && time !== 0)) return false
    previous = time
    if (!frame.pose || typeof frame.pose !== "object" || Array.isArray(frame.pose)) return false
    const current = new Map<string, number[]>()
    for (const [part, angles] of Object.entries(frame.pose)) {
      if (!names.includes(part) || !Array.isArray(angles) || angles.length !== 3 ||
          !angles.every(n => Number.isFinite(n) && Math.abs(n) <= 180)) return false
      current.set(part, rotation(angles))
    }
    if (!first) first = current
    else if (!moved) {
      for (const name of names) {
        if (timeline && !current.has(name)) continue
        const a = first.get(name) ?? rest
        const b = current.get(name) ?? rest
        const dot = a.reduce((sum, component, i) => sum + component * b[i], 0)
        if (1 - Math.abs(dot) > 1e-10) { moved = true; break }
      }
    }
  }
  return moved
}

function quota(error: unknown) {
  const err = error as {status?: number, message?: string}
  return err?.status === 429 || /daily free allocation|quota exceeded|too many requests|\b429\b/i.test(err?.message ?? "")
}

const timelineInstructions = "Design sparse joint tracks at 30 FPS. Return JSON {frames:[{frame:0,pose:{}},...]}. " +
  "Use 2-64 distinct sorted integer frame indices from 0 to 300, starting at 0. Honor every requested frame number exactly. " +
  "A pose maps body part names to limb-local XYZ rotation degrees in [-180,180]. Joints interpolate between their own keys " +
  "and hold their final pose. Use shoulder and elbow rotations to position a hand; the wrist rotates it. For R6 use the whole arm."
const reviewInstructions = " Review the supplied draft against the prompt. Inspect timing, repeated keys on the same joint, " +
  "which arm or hand moves, coordination, rig compatibility and loop continuity. Correct mistakes and recheck. " +
  "Return {approved:true,frames:[...complete reviewed timeline...]} only if it meets the brief. Otherwise return {approved:false}."

class ProviderError extends Error {
  status: number
  constructor(status: number, message: string) { super(message); this.status = status }
}

async function ask(env: Env, input: {messages: Chat, max_tokens: number, response_format: {type: string}}) {
  let content
  try {
    const result = await env.AI.run("@cf/qwen/qwen3.8-27b", {...input, reasoning_effort: "medium"})
    content = result.choices?.[0]?.message.content
  } catch (error) {
    if (!quota(error)) throw new ProviderError(502, "AI service unavailable. Try again later.")
    if (!env.OPENROUTER_API_KEY) throw new ProviderError(429, "Free AI limit reached. Try again later.")
    const fallback = await fetch("https://openrouter.ai/api/v1/chat/completions", {
      method: "POST", headers: {Authorization: "Bearer " + env.OPENROUTER_API_KEY, "Content-Type": "application/json"},
      body: JSON.stringify({...input, model: "openrouter/free"})
    }).catch(() => null)
    if (!fallback?.ok) throw new ProviderError(fallback?.status === 429 ? 429 : 503, "Free backup unavailable. Try again later.")
    const response = await fallback.json().catch(() => null) as any
    content = response?.choices?.[0]?.message?.content
  }
  return JSON.parse(content ?? "")
}

export default {
  async fetch(req: Request, env: Env) {
    if (new URL(req.url).pathname !== "/generate") return reply(404, {error: "Unknown route"})
    if (req.method !== "POST") return reply(405, {error: "Use POST"})
    const body = await req.json().catch(() => null) as any
    if (!body || (body.rig !== "R6" && body.rig !== "R15") ||
        typeof body.prompt !== "string" || !body.prompt.trim() || body.prompt.length > 800)
      return reply(400, {error: "Select a rig and enter up to 800 characters."})
    const parts = limbs[body.rig as keyof typeof limbs]
    const messages: Chat = [
      {role: "system", content: "Author a short Roblox animation as JSON only. Format: " +
        '{"frames":[{"t":0,"pose":{}},{"t":0.5,"pose":{"Head":[0,15,0]}}]}. ' +
        "Design the beat timing and weight shifts before encoding 3 to 16 poses, increasing times in seconds starting at zero, duration <=10. " +
        "Angles are Motor6D-local XYZ degrees from rest, -180 to 180; absent parts reset to neutral. " +
        "Use anticipation and follow-through. For runs alternate contact, compression, passing and flight. Use knees, ankles and elbows if available, keep supporting joints posed, and close requested loops. Allowed body part names: " + parts.join(", ")},
      {role: "user", content: body.prompt.trim()}
    ]
    if (typeof body.looped === "boolean") {
      messages[0].content += body.looped ? " Match first and final poses for a seamless loop." : " Generate a one-shot clip."
    }
    const input = {messages, max_tokens: 4200, response_format: {type: "json_object"}}
    try {
      if (body.timeline === true) {
        const brief = [{role: "system", content: timelineInstructions + " Rig joints: " + parts.join(", ") +
          (body.looped ? ". Create a seamless loop." : ". Create a one-shot.")}, messages[1]]
        const draft = await ask(env, {...input, messages: brief})
        if (!Array.isArray(draft?.frames) || draft.frames.length > 64)
          return reply(502, {error: "AI returned an invalid draft."})
        const review = await ask(env, {...input, messages: [
          {role: "system", content: brief[0].content + reviewInstructions},
          {role: "user", content: JSON.stringify({prompt: body.prompt, draft})}
        ]})
        if (review?.approved !== true || !Array.isArray(review.frames))
          return reply(422, {error: "AI review did not approve this animation."})
        if (!validClip(review, parts, true)) return reply(502, {error: "Reviewed poses failed joint or timing checks."})
        return reply(200, {reviewed: true, frames: review.frames})
      }
      const clip = await ask(env, input)
      if (validClip(clip, parts)) return reply(200, {frames: clip.frames})
    } catch (error) {
      if (error instanceof ProviderError) return reply(error.status, {error: error.message})
    }
    return reply(502, {error: "The model returned an invalid animation. Try a shorter prompt."})
  }
}
