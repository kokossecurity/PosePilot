import test from "node:test"
import assert from "node:assert/strict"
import worker from "./index.ts"

const clip = {frames: [{t: 0, pose: {}}, {t: 0.6, pose: {Head: [0, 20, 0]}}]}
const call = (run, body = {rig: "R6", prompt: "Nod twice"}, extra = {}) => worker.fetch(
  new Request("https://worker.test/generate", {method: "POST", body: JSON.stringify(body)}),
  {AI: {run}, ...extra})
const output = data => ({choices: [{message: {content: JSON.stringify(data)}}]})

test("translates prompts for both rig types", async () => {
  for (const rig of ["R6", "R15"]) {
    const response = await call(async (model, input) => {
      assert.match(model, /^@cf\/qwen\//)
      assert.equal(input.messages[1].content, "Wave")
      assert.equal(input.messages[0].content.includes("RightHand"), rig === "R15")
      return output(clip)
    }, {rig, prompt: "Wave"})
    assert.equal(response.status, 200)
    assert.deepEqual(await response.json(), clip)
  }
})
test("rejects empty prompt and unsupported rig before inference", async () => {
  for (const body of [{rig: "R6", prompt: " "}, {rig: "R8", prompt: "Jump"}]) {
    assert.equal((await call(() => assert.fail(), body)).status, 400)
  }
})
test("rejects invalid keyframes", async () => {
  for (const frame of [{t: 0, pose: {Head: [0, 1, 0]}}, {t: 1, pose: {RightHand: [0, 0, 1]}},
    {t: 1, pose: {Head: [999, 0, 0]}}]) {
    assert.equal((await call(() => output({frames: [clip.frames[0], frame]}))).status, 502)
  }
})
test("exhausted quota with and without a free backup", async t => {
  const exhausted = () => { throw new Error("daily free allocation exceeded") }
  assert.equal((await call(exhausted)).status, 429)
  t.mock.method(globalThis, "fetch", async (_url, init) => {
    assert.equal(JSON.parse(init.body).model, "openrouter/free")
    return Response.json(output(clip))
  })
  assert.equal((await call(exhausted, undefined, {OPENROUTER_API_KEY: "test"})).status, 200)
})

test("validates changes in effective joint orientation over the clip", async () => {
  const cases = [
    [[{Head: [0, 25, 0]}, {Head: [0, 25, 0]}], 502],
    [[{}, {Head: [0, 0, 0]}], 502],
    [[{Head: [0, -180, 0]}, {Head: [0, 180, 0]}], 502],
    [[{Head: [180, 180, 180]}, {}], 502],
    [[{Head: [0, 25, 0]}, {}], 200],
    [[{}, {Head: [0, 10, 0]}, {}], 200],
    [[{Head: [0, 25, 0]}, {Head: [0, 25, 0]}, {Head: [0, 26, 0]}], 200],
    [[{}, {Head: [0, 25, 0]}, {Head: [0, 999, 0]}], 502],
  ]
  for (const [poses, status] of cases) {
    const frames = poses.map((pose, t) => ({t, pose}))
    assert.equal((await call(() => output({frames}))).status, status, JSON.stringify(poses))
  }
})

test("hosted timeline requires a review of the draft, and returns the corrected poses", async () => {
  const draft = {frames: [{frame: 0, pose: {}}, {frame: 20, pose: {RightHand: [0,20,0]}}]}
  const frames = [...draft.frames, {frame: 40, pose: {RightHand: [0,-15,0], Head: [0,10,0]}}]
  const request = {timeline: true, rig: "R15", prompt: "Wave at frame 20, reverse at frame 40"}
  for (const [review, status] of [[{approved:true, frames},200], [{approved:false,frames},422],
    [{approved:true,frames:[draft.frames[0],{frame:20,pose:{Tail:[1,0,0]}}]},502]]) {
    let calls = 0
    const response = await call((_model, input) => {
      if (++calls === 1) return output(draft)
      assert.deepEqual(JSON.parse(input.messages[1].content), {prompt:request.prompt,draft})
      return output(review)
    }, request)
    assert.equal(calls, 2)
    assert.equal(response.status, status)
    if (status === 200) assert.deepEqual(await response.json(), {reviewed:true,frames})
  }
})
