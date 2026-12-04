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
        // No cap: mlx-qwen-llm-swift 0.9.0 builds against 0.84.0's contract (Quant.int2), and its Quant switches carry a
        // default for the next case (AB-A-0344).
        .package(url: "https://github.com/xocialize/mlx-engine-swift.git", from: "0.82.1"),
        // 0.9.0 on: it builds against engine 0.84.0 and later, fills LLMResponse.usage, and holds no session between
        // calls (it never reused its cache on mlx-swift-lm 3.33, AB-T-0702).
        .package(url: "https://github.com/xocialize/mlx-qwen-llm-swift.git", from: "0.9.0"),
        // The fleet's mlx-swift (AB-D-0264), named at the root so it, and not ml-explore's, is the one every dependency
        // builds against: upstream 0.33.0 aborts on an M5 for the long masked prefills Qwen 3.5 makes (AB-R-1009).
        .package(url: "https://github.com/xocialize/mlx-swift", from: "0.33.1"),
        // 0.9.0: moss-image profile v4 leaves out blank optional fields before its script runs (AB-A-0344); fibo2 serves
        // fibo-2-edit-turbo too (AB-A-0350). 0.8.1 let the flux2-klein profile serve klein-4b-rdm.
        .package(url: "https://github.com/xocialize/prompt-enhance-kit-swift.git", from: "0.9.0"),
        // prompt-inproc counts the answers' tokens with the model's own tokenizer (written before mlx-qwen-llm-swift 0.9.0 filled
        // LLMResponse.usage; moving it over is a follow-up).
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
