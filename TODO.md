# AttributedEditor TODO

- [ ] Work on regex/styling etc support for HTML comments
- [ ] Work out why line numbers seem to cause fallback down to TextKit 1
- [ ] Work out if we can still support styling and overall behaviour even when back on TextKit 1
- [ ] Figure out the difference (if any) between accessing Env values via e.g. `@Environment(\.example) private var example` on `AttributedEditorView`, vs via the `Context` (`NSViewRepresentableContext<Self>`) provided by methods like `makeNSView(context:)`