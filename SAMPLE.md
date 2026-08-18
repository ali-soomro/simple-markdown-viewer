# Markdown Viewer Test

A quick test of GFM features.

## Inline

Regular paragraph with **bold**, *italic*, `inline code`, and a [link](https://github.com).

## Lists

- Item one
- Item two
  - Nested
- Item three

### Task list

- [x] Done
- [ ] Pending
- [ ] Another

## Table

| Feature | Status |
|---------|--------|
| Tables  | ✓      |
| Code    | ✓      |
| Mermaid | ✓      |

## Code

```swift
struct ContentView: View {
    var body: some View {
        Text("Hello")
    }
}
```

```python
def hello(name):
    return f"Hello, {name}!"
```

## Mermaid

```mermaid
graph TD
    A[Open .md] --> B[WKWebView]
    B --> C[markdown-it]
    C --> D[Rendered]
    B --> E[FileWatcher]
    E -->|file changed| C
```

## Blockquote

> Match GitHub's rendering.
>
> Live reload when the file changes.
