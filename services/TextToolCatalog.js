.pragma library

var processingTools = [
    { id: "stats", name: "Text statistics", external: false },
    { id: "clean", name: "Clean whitespace", external: false },
    { id: "uppercase", name: "UPPERCASE", external: false },
    { id: "lowercase", name: "lowercase", external: false },
    { id: "image_search", name: "Image search", external: false },
    { id: "summarize", name: "Summarize", external: true },
    { id: "explain", name: "Explain", external: true },
    { id: "rewrite", name: "Rewrite", external: true },
    { id: "translate", name: "Translate", external: true }
];
var allTools = [{ id: "copy", name: "Copy", external: false }].concat(processingTools);
var defaults = ["copy", "translate", "summarize", "explain", "rewrite", "image_search"];
