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

export function validClip(value: any, names: string[]) {
  if (!Array.isArray(value?.frames) || value.frames.length < 2 || value.frames.length > 16) return false
  let previous = -1
  const rest = [0, 0, 0, 1]
  let first: Map<string, number[]> | undefined
  let moved = false
  for (const frame of value.frames) {
    if (!Number.isFinite(frame?.t) || frame.t <= previous || frame.t > 10 || (previous < 0 && frame.t !== 0)) return false
    previous = frame.t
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
    let content
    try {
      const result = await env.AI.run("@cf/qwen/qwen3.8-27b", {...input, reasoning_effort: "medium"})
      content = result.choices?.[0]?.message.content
    } catch (error) {
      if (!quota(error)) return reply(502, {error: "AI service unavailable. Try again later."})
      if (!env.OPENROUTER_API_KEY) return reply(429, {error: "Free AI limit reached. Try again later."})
      const fallback = await fetch("https://openrouter.ai/api/v1/chat/completions", {
        method: "POST", headers: {Authorization: "Bearer " + env.OPENROUTER_API_KEY, "Content-Type": "application/json"},
        body: JSON.stringify({...input, model: "openrouter/free"})
      }).catch(() => null)
      if (!fallback?.ok) return reply(fallback?.status === 429 ? 429 : 503, {error: "Free backup unavailable. Try again later."})
      const response = await fallback.json().catch(() => null) as any
      content = response?.choices?.[0]?.message?.content
    }
    try {
      const clip = JSON.parse(content ?? "")
      if (validClip(clip, parts)) return reply(200, {frames: clip.frames})
    } catch { /* Invalid output follows the same retry path as invalid poses. */ }
    return reply(502, {error: "The model returned an invalid animation. Try a shorter prompt."})
  }
}
