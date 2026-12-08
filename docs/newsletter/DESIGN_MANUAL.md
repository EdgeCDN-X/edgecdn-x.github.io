---
title: EdgeCDN-X Newsletter Design Manual
description: Local website branding translated into email-safe MJML
version: 2.0
last-updated: 2026-12-08
---

# EdgeCDN-X Newsletter Design Manual

Use this design for new editions from December 2026 onward. Leave past editions
unchanged.

## Design Source

Read the local `edgecdnx.com` project, not the deployed website:

- `../edgecdnx.com/src/styles.css`: shared branding and typography.
- `../edgecdnx.com/src/app/home/home.html`: current homepage composition.
- `../edgecdnx.com/src/app/home/home.css`: homepage colors, labels, borders, and buttons.

Paths are relative to the documentation repository root. The current homepage
uses an editorial, infrastructure-oriented layout: white surfaces, pale-blue
sections, large dark headings with blue emphasis, numbered labels, thin borders,
and a dark contrast section. Translate that visual language, not its DNS-specific
copy, into each newsletter.

## Email Color Palette

| Usage | Hex |
| --- | --- |
| Main surfaces | `#ffffff` |
| Body and alternate sections | `#f2f8fc` |
| Primary text and dark panels | `#353333` |
| Secondary text | `#666b73` |
| Heading emphasis | `#3472ed` |
| Primary buttons, links, and labels | `#013bff` |
| Accent rules | `#01b1ff` |
| Borders | `#d7dce3` |
| Text on dark panels | `#ffffff` |

Use solid hex colors. Do not copy website CSS variables, `color-mix()`, gradients,
grid backgrounds, shadows, animations, or hover-dependent interactions.

## Typography

The website uses Manrope for body copy and Space Grotesk for display text.
For reliable email rendering, use `Arial, Helvetica, sans-serif`; do not require
remote fonts. Carry over hierarchy, weight, and spacing instead.

- Body: 16px, line-height 1.7.
- Hero: 38px, bold, line-height 1.1; keep lines short enough for mobile.
- Section headings: 25px, bold, line-height 1.2.
- Eyebrows and numbered labels: 11px, bold, 2px letter spacing, uppercase.
- Secondary copy: 14px; footer: 12px.
- Use semantic `h1` and `h2` elements inside `mj-text`, with margins reset.
- Keep inline text links underlined and descriptive.

## Layout

- One column, 600px maximum body width.
- Main section padding: 32px vertically, 24px horizontally.
- White header with the full-color logo, left-aligned at 180px.
- Public logo URL: `https://edgecdnx.com/logo.png`; alt text: `EdgeCDN-X`.
  This corresponds to `public/logo.png` in the local website project.
- Pale-blue hero with a short cyan rule, issue date, headline, and concise summary.
- Numbered content sections separated by 1px borders.
- Optional dark contrast panel with a 3px cyan top border.
- Primary buttons: `#013bff`, white bold 14px text, 3px radius,
  15px by 20px inner padding. Limit to three main buttons per issue.
- Dark social/company footer, then the listmonk subscription footer on white.

### Base MJML Attributes

```mjml
<mj-attributes>
    <mj-all font-family="Arial, Helvetica, sans-serif" />
    <mj-text color="#353333" font-size="16px" line-height="1.7" padding="0 0 16px" />
    <mj-section padding="32px 24px" />
    <mj-button background-color="#013bff" color="#ffffff" border-radius="3px"
        font-size="14px" font-weight="bold" inner-padding="15px 20px"
        align="left" padding="8px 0 0" />
</mj-attributes>
```

## Images and Video

- Use publicly accessible HTTPS assets with meaningful alt text.
- Link video thumbnails to the supplied video URL; include a visible text link
  or button for readers who block images. Do not embed iframes or video players.
- YouTube thumbnails may use `https://i.ytimg.com/vi/{video-id}/hqdefault.jpg`.
- Verify image responses are images, not HTML fallback pages.

## Tracking and Footer

Every external HTTP(S) navigation `href` must end with exactly one literal
`@TrackLink`, after the full query string or fragment. Do not modify asset `src`
URLs, `mailto:` links, internal anchors, or listmonk template values.

Use direct social links to avoid MJML social-sharing URL rewrites:

- YouTube: `https://www.youtube.com/@edgecdnx@TrackLink`
- X: `https://x.com/EdgecdnX@TrackLink`
- GitHub: `https://github.com/EdgeCDN-X@TrackLink`

Company text: `2026 TboTech s.r.o. - EdgeCDN-X`, then `Slovakia`.
Use the issue's year for future editions.

Embed [listmonk-footer.html](./listmonk-footer.html) inside `mj-raw`. Preserve
`{{ UnsubscribeURL }}`, `{{ MessageURL }}`, localization expressions, and
`{{ TrackView }}` exactly.

## Storage and Validation

- New files: `docs/newsletter/{year}/{month-short}-{year}.mjml`.
- December reference: [dec-2026.mjml](./2026/dec-2026.mjml).
- Historical editions remain in their existing locations.
- Generate a distributable HTML sibling only when explicitly requested.
- Validate with MJML strict validation; temporary rendering for validation is
  fine, but do not save unsolicited HTML deliverables.
- Check the 50-100 character preview, footer placeholders, tracked links, and
  image destinations. Inspect compiled links too if rendering for validation.
- Preview at desktop and mobile widths; check wrapping, image scaling, and
  horizontal overflow. Browser preview is not a substitute for email-client
  testing in Gmail, Outlook, and Apple Mail before sending.

## Content

Ground claims in current local documentation and implementation. Distinguish
development work from production availability; do not imply a feature is hosted
or generally available solely because source code exists.

See the [bootstrap newsletter skill](../../.github/skills/bootstrap-newsletter/SKILL.md)
for the complete creation workflow.
