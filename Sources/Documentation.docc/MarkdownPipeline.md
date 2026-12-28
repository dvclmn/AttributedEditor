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

A table would need a different decision at the parser boundary. Recognise a header and separator together, retain cell and pipe ranges, and specify which cell contents permit inline parsing. Test escaped pipes and examples inside fences before exposing table ranges to SumBuddy. Keep annotation interpretation and arithmetic in the app.

## Scope and next steps

The current subset handles top-level fences, ATX heading prefixes and same-line code spans. The standard configuration styles H1 through H3. Emphasis and images remain local rules. Nested containers, multiline code spans, full escape and emphasis rules, and tables are outside this first pass. The legacy public regex patterns alone do not describe the parser.

- Extend the fixtures with edit sequences, marked text and stale results. Use the full pass as a reference for incremental work.
- Measure parsing, conversion, composition and TextKit time separately. Cache semantic results for appearance changes and restrict attribute writes to changed regions, including formerly styled text.
- Reparse from a safe boundary until block state and source agree again. Deleting a closing fence can invalidate the entire suffix.
- Consider deferring offscreen work after measuring layout and scrolling with changing font sizes.
