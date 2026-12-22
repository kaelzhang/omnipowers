# UI Prototype

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Variant Matrix

Variant matrix — structurally distinct UI variations on one route (differing in layout, information hierarchy, and primary affordance rather than palette swaps, copy tweaks, or spacing changes), switchable live in the host UI.

- Building a variant matrix → you SHOULD build 3 variants, varying between 2 and 5 only when the design question has fewer or more genuinely distinct structural directions.
- Building a variant matrix → you MUST NOT exceed 5 variants, share a layout shell across variants, trigger real mutations, or introduce a new package manager, runtime, or styling library.
- Authoring each variant → it MUST use the host project's existing component library and styling system, export a clearly named component (`VariantA`, `VariantB`, …), and redo under an explicit structural constraint when two drafts converge on the same structure.
- Variants render leaf widgets already on the host page → they MAY reuse those existing small leaf components.

## Host-Page Embedding, Switcher & Production Gate

- Embedding variants → you MUST embed them in an existing host page by default with real chrome, data shape, and density.
- No plausible host page exists → you MAY create a bare route following project routing conventions with `prototype` in its path ONLY under this condition, recording next to the design question why no host page applies.
- The host UI framework has no existing variant or preview switcher → you SHOULD wire switching to a `?variant=` router query parameter and a high-contrast floating bottom-center pill switcher, unless the host's routing or layout requires a different non-intrusive switch control:

```
variant = searchParams.get("variant") ?? "A"
renderVariant(variant, data)   // VariantA | VariantB | VariantC
renderPrototypeSwitcher(["A", "B", "C"], variant)
```

- Keyboard shortcuts switch variants → the switcher MUST NOT intercept keys while an input, textarea, or contenteditable element is focused.
- Guarding builds and handover → prototype variants and switchers MUST be unreachable in production builds via a build-time non-production check and MUST NOT be promoted to production code as-is.
