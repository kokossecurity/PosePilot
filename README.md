# PosePilot

Generate short, editable Roblox animations from a motion prompt. Select one standard R6 or R15 model with Motor6D or AnimationConstraint joints. PosePilot detects the rig type, builds a KeyframeSequence under the rig's AnimSaves container, and plays the generated movement in its docked preview. Studio Undo removes the generated sequence.

## Install and try it

1. Download `PosePilot.rbxmx` from this branch into Studio's local plugins folder (Plugins tab) and restart Studio.
2. Open **PosePilot**, select one R6 or R15 rig model, and type **slowly wave your left arm twice**.
3. Click **Generate preset**. The plugin previews the movement and saves an editable KeyframeSequence under the rig’s **AnimSaves**.

**Loop: Auto** recognizes prompts such as “looping run” or “walk cycle.” Click it to force **On** or **Off**. Looping clips repeat in the preview and save with looping enabled. Use **Stop** to end a preview. Appearance edits on the same rig keep the current generation and playback active.

With an empty Worker URL, generation runs inside Studio using procedural keyframes. Supported motions are wave, punch, kick, nod, bow, walk and run, one per prompt. Add left/right for one-sided gestures, fast/slow for speed, or twice/thrice for repeats. For more open-ended prompts, enter a deployed AI Worker origin in the optional field.

## Timed motions

In AI mode, specify exact frames at 30 FPS, with frame 0 as the start. For example: “At frame 20 raise the right hand to chest level, turn the head at frame 30, then extend the hand forward at frame 40.” Each joint interpolates between its own keys and holds its final pose. R6 uses the entire arm for hand gestures. PosePilot checks the reviewed timeline before creating Studio keyframes. The updated hosted path requires deploying the matching Worker.

## Local AI generation

For original motions, start Ollama on the same computer as Studio and install the model with `ollama pull qwen2.5-coder:7b`. Enter **ollama** in the Generator field, click outside it, and select **Generate with Ollama**. Allow the local network request if Studio asks. The plugin requests a storyboard, drafts joint tracks, then asks the model to review and correct the draft before saving. This mode needs no API key. The blank field still selects the instant preset generator.

## Optional hosted AI backend

One Worker serves all plugin installations that use its URL. Only the motion prompt and rig type are sent. The source ships without a hosted endpoint.

1. Use a Cloudflare Workers **Free** account with Workers AI available. From the repository's `worker` directory, run `npx wrangler@4 login` and `npx wrangler@4 deploy`. The configuration binds Workers AI as `AI`.
2. Copy the HTTPS Worker origin printed by Wrangler. The Worker uses Qwen3.8-27B. On the Free plan it stops at the account's free quota.
3. Optional: from the same directory run `npx wrangler@4 secret put OPENROUTER_API_KEY` to enable the free-model router when Cloudflare reports a quota limit. Keep the key in the Worker. Without that secret, exhaustion returns a limit message.
4. Keep a test deployment URL within your beta group. Anyone with the URL can use its shared quota. There is no per-user allowance in this version.

## Check the plugin workflow

From the repository root, `lua5.4 tests/studio_workflow.lua` exercises motion validation, appearance edits during generation and playback, loop export and playback, and stale-result handling with simulated Studio events. Verify visual playback separately in Roblox Studio.

## Check the Worker

With Node.js 24 or later, run `node --test worker/index.test.mjs` from the repository root. Tests use mock inference, including quota exhaustion. To check a deployment, POST JSON to `/generate` with `rig` set to `R6` or `R15` and a nonempty `prompt`; a successful response contains timed pose frames.

## Package for users

Run `python3 package_plugin.py` for the offline build. To bundle an existing shared Worker, run `python3 package_plugin.py https://YOUR-WORKER.YOUR-SUBDOMAIN.workers.dev` with its real origin. Distribute the resulting `PosePilot.rbxmx` as the local plugin (or publish the plugin through Studio). The release embeds only the public origin and hides the URL setting. Users install, select their rig, enter a prompt, and allow the network request if Studio asks. Provider secrets stay on the Worker.
