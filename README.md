# gaea-plugin-prompt-enhance

The LLM plugin for [Gaea](https://github.com/xocialize-code/gaea): prompt enhancement. It rewrites a short prompt into the
caption an image model was trained on, with that model's own profile from
[prompt-enhance-kit](https://github.com/xocialize/prompt-enhance-kit-swift), on Qwen3.5 (Apache-2.0) through
[mlx-qwen-llm-swift](https://github.com/xocialize/mlx-qwen-llm-swift). Add it by its repo URL:

```bash
gaea plugins add https://github.com/xocialize-code/gaea-plugin-prompt-enhance
```

## What it does

- **Two backbones**, as pixel-agency-image-engine runs them: `qwen3.5-4b` (int4, about 2 GB) for the prose profiles,
  and `qwen3.5-9b` (int4, about 4.5 GB) for the structured ones.
- **One helper, `x-gaea.prompt.enhance`**, which Gaea calls and never offers to clients. It takes the prompt and
  `profile`, `task`, `mode` (`auto` or `always`), `target_size`, `temperature` (0 is greedy) and `timeout_s`, and
  answers `prompt`, `outcome` and `attempts`, plus `suggested_size` and `canvas` for a structured profile.
- **The profiles stay here.** The manifest lists only the facts their decision reads: the models each serves, its
  policy, its tasks, and when a prompt goes as typed (GPP-1 §4.4). Gaea reads those facts, decides whether a prompt
  needs the model at all, and calls the helper only when it does.

| Profile | Models | Policy | Backbone |
|---|---|---|---|
| `flux2-klein` | klein-4b, klein-4b-base, klein-4b-rdm | recommended (a prompt of 60+ words goes as typed) | 4B |
| `qwen-image` | qwen-image-flash | recommended (60+ words) | 4B |
| `z-image` | z-image-turbo, z-image | optional (rewritten only with `prompt_enhance: on`) | 4B |
| `mage-flow` | mage-flow, mage-flow-turbo | optional | 4B |
| `sensenova-u1.5` | the SenseNova U1.5 models | recommended; answers Render JSON | 9B |
| `moss-image` | moss-image-sft, moss-image-base | optional; answers a layout for a canvas (profile v4 from 0.2.1: blank optional fields are left out before the layout is checked) | 9B |
| `fibo2` | fibo-2-dev, fibo-2-edit-turbo (from 0.2.1) | recommended, at any length; answers one VGL caption (JSON, 2,900 to 6,200 characters) | 9B |

In Gaea, the image normalizer runs the rewrite before the image model, and reports it in
`effective.model_params.prompt_enhancement`. `image.enhance_prompt` previews it without generating.

- **Edits.** The backbones read text only, so an edit's instruction goes as typed (`needs_vision`) for every profile
  but one. `fibo2` rewrites an edit from the words alone, into the imperative form Fibo 2.0 was trained on
  (`{"edit_instruction": "…"}`), and from 0.2.0 the manifest says so (`text_only_tasks`, GPP-1 §4.4). Gaea reads that
  fact from 1.9.1, and from Gaea 1.11.0 (pixel-agency-normalizer 0.5.1) the normalizer asks the enhancer for that
  edit; up to 1.10.0 every edit's instruction goes as typed.
- **Needs Gaea 1.9.0.** 0.2.1 is on prompt-enhance-kit-swift 0.9.0 and mlx-qwen-llm-swift 0.9.0, with mlx-engine-swift
  no longer capped below 0.84.0 (resolved at 0.83.0, Gaea 1.13.0's engine) and the fleet's mlx-swift 0.33.2.
- **Sampling.** Gaea sends `temperature` 0.7. A profile's own sampler wins where it sets one: `fibo2` runs at 0.2 and
  `moss-image` at 0.3, each with up to 4,096 tokens.

## Build and check locally

```bash
scripts/build-plugin.sh
```

```bash
scripts/check-plugin.sh
```

`check-plugin.sh` rewrites a prompt with the Klein profile on the 4B over GPP, greedy, with every `.build` folder
hidden. A control then shows that the bare worker, outside the bundle, can't find MLX's metallib.

```bash
swift build -c release --product prompt-inproc && scripts/golden.sh <out-dir>
```

`golden.sh` runs every profile's rewrite greedy over GPP and in-process (`prompt-inproc`: MLXServeEngine, the same
backbone and enhancer), and compares the texts: a generate for each profile, and `fibo2`'s edit instruction. `scripts/release.sh` builds, checks, notarizes with the fleet's
`mlx-notary` profile and publishes the GitHub release; see the
[demo plugin](https://github.com/xocialize-code/gaea-plugin-demo) for signing and CI secrets.

## Licence

The plugin is Apache-2.0 (Gaea G-21). Qwen3.5's weights are Apache-2.0. The profiles' vendor prompts keep their own
licences, which prompt-enhance-kit records.
