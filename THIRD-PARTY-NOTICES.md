---
type: notices
description: Third-party code notices for Touchbar Rheingold.
last-updated: 2026-12-29
last-model: claude-opus-5-6
last-change: "the R (TCH-05); earlier: lobehub/lobe-icons listed (TCH-02)"
---

# Third-party notices

## nokzon/touchbar-claude

Used in: `Sources/TouchbarPlatform/PrivateTouchBar.swift` (dlsym / class-method call shapes of the private DFRFoundation and NSTouchBar system modal API).

Also used in: `Sources/TouchbarUI/Mascots/Claude/` (the animated Claude mascot: model, poses, renderer, props and celebration, ported from upstream `Sources/Mascot.swift`; private declarations made internal, type names prefixed with `Claude`, the text drawing dropped).

Also used in: `Sources/TouchbarUI/Bar/InfoStrip.swift` (chip style and gauge of the info items, ported from upstream `Sources/Details.swift` `DetailsRenderer`; drawn unflipped, fed by `InfoChip`).

```
MIT License

Copyright (c) 2026 Janelle Tan

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## lobehub/lobe-icons

Used in: `Resources/icons/` (thirteen files of `packages/static-svg/icons`, unmodified except for a header comment and spaces between the numbers of the Gemini path). The logos are trademarks of their owners and only name the model a session runs on.

```
MIT License

Copyright (c) 2023 LobeHub

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## The R

`Resources/r-glyph.json` is the logo of Kraftreich, an outline drawn from the typeface Warbler. It is not covered by the MIT licence of this repo nor by the licences above, and not free for other use. In a version of your own delete the file, and the app draws a plain serif R, or make one of your own with `scripts/extract-glyph.swift`. No font file is part of this package.
