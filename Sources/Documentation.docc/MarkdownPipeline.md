# From a keystroke to styled Markdown

Type the second closing backtick in the heading below. AE can now recognise a whole code span within the heading.

~~~markdown
# ``Sharing/AppStorageKey``
~~~

1. The coordinator updates the binding immediately, advances its revision and cancels pending highlighting. After 100 ms of quiet it takes a copy of the source for background analysis.
2. `MarkdownParser` recognises a line with a heading prefix and a code span. Its ranges preserve the source exactly, including both pairs of backticks. The parser target has no AppKit dependency.
3. `MarkdownHighlighter.highlight` translates these ranges into heading content, code content and delimiter runs. Local regex rules for emphasis and images only inspect gaps outside code.
4. `StyleSpan.compose` splits overlapping runs at their boundaries. The symbol name has two layers in order, heading content and inline code content. Each pair of backticks instead has heading content and inline code syntax.
5. The coordinator checks the revision, source and marked text before touching the view. `ThemeResolver` inherits font traits and multiplies each scale by the enclosing point size. At a 20 pt base, H1 at 1.4 and code at 1.0 yield 28 pt. A theme can use 0.98 for a 27.44 pt optical adjustment. The inner foreground colour wins.
6. `NSTextView.applyStyles` resets the document to its defaults and adds the resolved attributes in one editing transaction. This preserves the default paragraph style and clears obsolete highlighting.

## Coordinates

`SourceRange` measures UTF-16 code units within one exact snapshot. In a prefix containing a waving hand and a space, Swift counts two Characters and TextKit advances three units. A precomposed é occupies one UTF-16 unit. An e followed by a combining acute occupies two. Swift considers these strings equal, so the editor checks their exact encoded contents before reusing positions. Keep the original line endings and never carry offsets across edits without mapping them.

## Adding a block

For a fenced block, the parser remembers the marker character, length and start of the body. A shorter marker cannot close it. An unfinished fence owns the remaining source. Its body never enters the inline rules, even if a theme omits fence styling. The highlighter assigns syntax to the markers, metadata to the info string and content to the body. The theme supplies the colours. TextKit needs no fence-specific branch.

## Typography

Set `\.editorBaseFont` for prose and `\.editorMonospacedFont` for code and tables. A nil or proportional second choice falls back to the fixed-pitch writing font or the system monospaced font. The writing size and enclosing heading scale still apply. The table layer fixes the same face and size across each row, including pipes and padding. Inline colours survive, even when a nested style would normally change the width.

## Editing a table

A matching header and separator identify a table outside fenced blocks. `MarkdownTable.tables(in:)` exposes read-only rows, cells, alignments and UTF-16 ranges for that exact string. Unescaped pipes separate cells except inside matched same-line code spans. A cell retains its original content separately from the padding. SumBuddy uses those same cells to interpret its annotation and price values.

Opt in with `.environment(\.editorTableEditing, true)`. Click to edit text normally. Escape selects the cell contents for navigation. Arrows move between cells, Return places the caret at the end of the selected content, and typing replaces it through native text input. A second Escape leaves navigation at the end of the table.

Tab and Shift–Tab traverse cells in reading order, skipping the separator. Tab after editing aligns complete rows. Tab from the last cell appends a row. Bind `Editor.alignTable()` to a menu command for explicit formatting. The formatter proposes row replacements with outer pipes, space padding and alignment colons. The coordinator applies them as one replacement and maps the logical cell back into the new text. Opening a document and changing fonts leave its characters untouched.

Formatting skips uneven rows and limits expansion of very large tables. Grapheme counts approximate widths for ordinary monospaced text. Tabs inside content, emoji, wide glyphs and wrapped lines can still disrupt alignment.

## Scope and next steps

The current subset handles top-level fences, ATX heading prefixes and same-line code spans. The standard configuration styles H1 through H3. Emphasis and images remain local rules. Nested containers, multiline code spans, and full escape and emphasis rules are outside this first pass. The legacy public regex patterns alone do not describe the parser.

- Extend the fixtures with edit sequences, marked text and stale results. Use the full pass as a reference for incremental work.
- Measure parsing, conversion, composition and TextKit time separately. Cache semantic results for appearance changes and restrict attribute writes to changed regions, including formerly styled text.
- Reparse from a safe boundary until block state and source agree again. Deleting a closing fence can invalidate the entire suffix.
- Consider deferring offscreen work after measuring layout and scrolling with changing font sizes.

## Inspecting a keystroke in SumBuddy

In a Debug build, press Option–Command–I. Try a heading containing inline code, then delete and restore the closing backtick. Put the caret on the first character inside the code.

- **Lines** shows the UTF-16 range of each visible visual line, then the ranges and layers of the composed style spans it intersects. A wrapped span can appear on multiple lines with the same full range. Hover for more detail. Orange indicates that there is no usable snapshot.
- **Tree** shows the parser's actual blocks. Expand the heading to see the marker, content and code. Bold and italic are inline highlighter rules, so look for their layers in Lines or Trace. Headings do not own subsequent paragraphs in this parser.
- **Trace** probes the character to the right of a caret or the spans touching a non-empty selection. It shows the first selection in detail, up to 30 spans, and keeps the last 40 events. A revision counts highlight requests, including font changes. Type rapidly to see cancellation requests, then change font to see cache reuse. The execution labels describe actor boundaries, not sampled thread IDs.

Try editing a table cell, pressing Tab and undoing. A command arriving before highlighting finishes may cause a synchronous table cache fill. The alignment event counts proposed row edits. A zero means the formatter found nothing to change. The InfoBar counts whitespace-separated words including Markdown punctuation, Swift characters and encoded units for the accepted source.

### Hosting the inspector

Import EditorCore and keep an optional `@State private var inspection: EditorInspection?` per editor. Apply `.editorInspector(inspection)` directly around the editor, keeping both columns at the same top edge. Set the state to `EditorInspection()` to open or nil to close. A host using ViewKit can put `EditorStatistics(inspection)` in its InfoBar after unwrapping the state.

The inspector shares the accepted parser document and composed spans. TextKit 2 supplies visual line fragments, including soft wraps. AppKit converts their midpoints to scroll-view coordinates and coalesces updates on the main queue. SwiftUI positions labels in a clipped column without feeding measurements back into the editor. The existing line-number ruler accesses the legacy layout manager and can disable this geometry. Leave that ruler off when inspecting lines.
