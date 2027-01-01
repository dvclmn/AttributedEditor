# AttributedEditor TODO

- [ ] Work on regex/styling etc support for HTML comments
- [ ] Work out why line numbers seem to cause fallback down to TextKit 1
- [ ] Work out if we can still support styling and overall behaviour even when back on TextKit 1
- [ ] Figure out the difference (if any) between accessing Env values via e.g. `@Environment(\.example) private var example` on `AttributedEditorView`, vs via the `Context` (`NSViewRepresentableContext<Self>`) provided by methods like `makeNSView(context:)`
- [ ] Find a way to balance noticeable debouncing (almost ‘waiting’ for the styling to be applied), in very lightweight scenarios, such as pressing Command B to make a few words bold, vs applying heavier optimisation in heavier scenarios
- [ ] Are there ways to improve how certain common or related tasks are modelled, such as Task cancellation, debouncing etc. To centralise more logic, make it easier to take in
- [ ] Figure out why scrolling feels a bit choppy, frame drops, laggy, despite Xcode debugger reporting low CPU usage
  - [ ] What work do we do on-scroll, specifically?
  - [ ] 
- [ ] Dial in line spacing for between headers and text
- [ ] Markdown inspector views
  - [ ] Add reference lines to lines of text, to help associate the right info with the right line
  - [ ] Separate both visibility and provision of required data, between infobar and the markdown inspector, allowing showing/hiding of either separately 
  - [ ] Use native Inspector modifier? Will this cause layout issues?
  - [ ] 