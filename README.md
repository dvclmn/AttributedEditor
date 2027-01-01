# AttributedEditor

A SwiftUI text editor for macOS 14 and later. You edit Markdown directly. The punctuation stays visible, and the editor uses fonts and colours to help you read it.

```swift
import AttributedEditor
import SwiftUI

struct NoteView: View {
  @State private var note = "# Shopping\n\nBuy *tea*"

  var body: some View {
    AttributedEditor($note)
  }
}
```

Your app reads and writes a plain `String`. The editor keeps the formatting in its own text storage, so saving the note only takes the Markdown source.

## What happens as you type?

Imagine you've typed `# *tea` and you add the final `*`.

1. **The text changes straight away.** [AttributedEditor](Sources/AttributedEditor/AttributedEditor.swift) wraps a native [NSTextView](Sources/EditorCore/Representable/AttributedEditorView.swift). AppKit inserts the asterisk. The [coordinator](Sources/EditorCore/Representable/Coordinator.swift) receives `textDidChange` and copies the new string into your binding.
2. **Highlighting waits for a pause.** The [coordinator](Sources/EditorCore/Representable/Coord+Helpers.swift) cancels any previous highlighting task and advances a revision number. After 100 ms without another edit, it takes a snapshot of the text and sends it for analysis off the main actor.
3. **The parser finds the structure.** [MarkdownParser](Sources/MarkdownParsing/MarkdownParser.swift) recognises a level-one heading. It records where the `#` and the heading content `*tea*` are in the original string. It also identifies code and tables, so the highlighter knows where inline rules can run.
4. **The highlighter labels the text.** [MarkdownHighlighter](Sources/MarkdownHighlighter/Highlighter/MarkdownHighlighter.swift) emits a `SyntaxRun` for each part of the heading. The italic rule now finds a matching pair of asterisks and adds three more runs, one for each marker and one for `tea`.
5. **Overlapping labels become spans.** [StyleSpan.compose](Sources/MarkdownHighlighter/Syntax/StyleSpan.swift) splits the text wherever a run starts or ends. Each span has one range and a list of all the labels that apply there.

| Text | Layers in order |
| --- | --- |
| `#` | Heading prefix |
| Space | No span, so it keeps the default styling |
| First `*` | Heading content, italic opening marker |
| `tea` | Heading content, italic content |
| Last `*` | Heading content, italic closing marker |

6. **The coordinator checks the result.** It checks for cancellation, the same revision, the same view and exactly the same source bytes. It also avoids styling while an input method is composing text. These checks keep old ranges from being applied to new text.
7. **The theme supplies the appearance.** [ThemeResolver](Sources/MarkdownHighlighter/Theme/Theme+Resolver.swift) turns each span's layers into AppKit attributes. With the [standard theme](Sources/MarkdownHighlighter/Theme/Theme+Standard.swift), the heading makes `tea` larger and bold, and the inner rule adds italics. The asterisks get their own colour.
8. **TextKit lays out and draws the text.** [applyStyles](Sources/EditorCore/TextView+Helpers.swift) resets the whole document to its default attributes, then adds each span's attributes in one batch. TextKit handles layout and drawing. The editor also picks up the attributes just before the insertion point for the next character, when there is one.

## What if you delete the last asterisk?

The edit makes the cached analysis and table positions stale straight away. The existing formatting can stay on screen during the short wait. On the next pass, the italic rule no longer matches. Resetting the defaults clears the old italics, and the heading styling goes back on.

The editor currently analyses and restyles the whole document after a typing pause. Changing the base font can skip both the wait and the parse when the cached spans still match the source.

## Further reading

- [Enabled syntax](Sources/MarkdownHighlighter/Highlighter/Support+Default.swift) lists the Markdown features highlighted by default. The editor supports a subset of Markdown.
- [From a keystroke to styled Markdown](Sources/Documentation.docc/MarkdownPipeline.md) covers nested code, UTF-16 ranges, tables and the limits of the parser.
