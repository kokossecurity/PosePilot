# PosePilot

Generate short, editable Roblox animations from a motion prompt. Select one standard R6 or R15 model with Motor6D joints. PosePilot detects the rig type, builds a KeyframeSequence under the rig's AnimSaves container, and plays the generated movement once in its docked preview. Studio Undo removes the generated sequence.

## Connect a free backend

One Worker serves all plugin installations that use its URL. Only the motion prompt and rig type are sent. The source ships without a hosted endpoint.

1. Use a Cloudflare Workers **Free** account with Workers AI available. From the repository's `worker` directory, run `npx wrangler@4 login` and `npx wrangler@4 deploy`. The configuration binds Workers AI as `AI`.
2. Copy the HTTPS Worker origin printed by Wrangler. The Worker uses Qwen3.8-27B. On the Free plan it stops at the account's free quota.
3. Optional: from the same directory run `npx wrangler@4 secret put OPENROUTER_API_KEY` to enable the free-model router when Cloudflare reports a quota limit. Keep the key in the Worker. Without that secret, exhaustion returns a limit message.
4. Keep a test deployment URL within your beta group. Anyone with the URL can use its shared quota. There is no per-user allowance in this version.

## Use in Roblox Studio

1. Place `PosePilot.lua` in the local plugins folder (Plugins tab) and restart Studio.
2. Open **PosePilot**, enter the Worker origin under **AI worker URL**, and click outside the field to save it. Each user needs the shared URL only once.
3. Select a character model, type a motion such as “Raise the right arm, wave twice, then return to neutral,” and click **Generate animation**. Allow the plugin to contact your Worker when Studio asks.
4. Watch the preview and find the editable KeyframeSequence under the selected rig's **AnimSaves**. Each successful request creates a new sequence. Changing selection during a request discards that result.

## Check the Worker

With Node.js 24 or later, run `node --test worker/index.test.mjs` from the repository root. Tests use mock inference, including quota exhaustion. To check a deployment, POST JSON to `/generate` with `rig` set to `R6` or `R15` and a nonempty `prompt`; a successful response contains timed pose frames.

## Package for users

After deploying the shared Worker, run `python3 package_plugin.py https://YOUR-WORKER.YOUR-SUBDOMAIN.workers.dev` with its real origin. Distribute the resulting `PosePilot.rbxmx` as the local plugin (or publish the plugin through Studio). The release embeds only the public origin and hides the URL setting. Users install, select their rig, enter a prompt, and allow the network request if Studio asks. Provider secrets stay on the Worker.
