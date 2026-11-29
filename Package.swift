// swift-tools-version: 6.2
import PackageDescription

// gaea-plugin-prompt-enhance: the LLM plugin (Gaea G-10, AB-T-0370). Qwen3.5 4B and 9B on mlx-qwen-llm-swift, behind
// prompt-enhance-kit's image-model profiles, served as Gaea's `x-gaea.prompt.enhance` helper. One worker executable on
// GaeaPluginKit, packaged as a signed .gaeaplugin by scripts/build-plugin.sh.
//
// prompt-inproc is not part of the plugin: it runs the same rewrite in-process through MLXServeEngine, on this package's
// one dependency resolution, as the reference a rewrite over GPP is compared against.
//
// GAEA_PLUGIN_KIT_PATH points the kit at a local checkout while you work on both.
let kitPath = Context.environment["GAEA_PLUGIN_KIT_PATH"]

let package = Package(
    name: "gaea-plugin-prompt-enhance",
    platforms: [.macOS(.v26)], // mlx-engine-swift's MLXToolKit requires macOS 26
    dependencies: [
        kitPath.map { .package(path: $0) }
            ?? .package(url: "https://github.com/xocialize-code/gaea-plugin-kit.git", from: "0.16.0"), // text_only_tasks (GPP-1 §4.4)
        // Below 0.84.0: its contract (1.68.0) adds Quant.int2, and mlx-qwen-llm-swift 0.7.0 switches over Quant
        // exhaustively (QwenModel.swift), so it doesn't build there. 0.83.0 is also Gaea 1.10.0's engine.
        .package(url: "https://github.com/xocialize/mlx-engine-swift.git", "0.82.1"..<"0.84.0"),
        // 0.7.0 on: it builds against engines from 0.75.0 (Quant.mxfp8 and .nvfp4) and is on mlx-swift-lm 3.33.
        .package(url: "https://github.com/xocialize/mlx-qwen-llm-swift.git", from: "0.7.0"),
        // The fleet's mlx-swift (AB-D-0264), named at the root so it, and not ml-explore's, is the one every dependency
        // builds against: upstream 0.33.0 aborts on an M5 for the long masked prefills Qwen 3.5 makes (AB-R-1009).
        .package(url: "https://github.com/xocialize/mlx-swift", from: "0.33.1"),
        .package(url: "https://github.com/xocialize/prompt-enhance-kit-swift.git", from: "0.8.1"), // the flux2-klein profile serves klein-4b-rdm
        // prompt-inproc counts the answers' tokens with the model's own tokenizer (mlx-qwen-llm-swift reports no usage).
        .package(url: "https://github.com/huggingface/swift-transformers", from: "1.2.1"),
    ],
    targets: [
        .target(
            name: "PromptEnhancePlugin",
            dependencies: [
                .product(name: "GaeaPluginKit", package: "gaea-plugin-kit"),
                .product(name: "MLXToolKit", package: "mlx-engine-swift"),
                .product(name: "MLXQwenLLM", package: "mlx-qwen-llm-swift"),
                .product(name: "PromptEnhanceKit", package: "prompt-enhance-kit-swift"),
            ]
        ),
        .executableTarget(
            name: "gaea-prompt-enhance-worker",
            dependencies: [
                "PromptEnhancePlugin",
                .product(name: "GaeaPluginKit", package: "gaea-plugin-kit"),
            ]
        ),
        .executableTarget(
            name: "prompt-inproc",
            dependencies: [
                "PromptEnhancePlugin",
                .product(name: "MLXQwenLLM", package: "mlx-qwen-llm-swift"),
                .product(name: "PromptEnhanceKit", package: "prompt-enhance-kit-swift"),
                .product(name: "MLXServeCore", package: "mlx-engine-swift"),
                .product(name: "MLXToolKit", package: "mlx-engine-swift"),
                .product(name: "Tokenizers", package: "swift-transformers"),
            ],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
    ]
)
