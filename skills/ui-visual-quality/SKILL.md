---
name: ui-visual-quality
description: Deliver clean, tidy UI and user-visible output — especially Telegram bots, replies, product posts and channel posts — by defining a golden before/after, checking RTL/clickable links/spacing/mobile width on the real dev render, and requiring owner preview approval before production.
---

# UI, visual and Telegram/channel quality gate

Use for any change to a screen, component, layout, styling, copy formatting,
bot reply format, product post, or channel post. Unit tests passing is not
visual evidence; "looks fine" is not evidence.

## 1. Before coding: pin the visual contract

- Quote the owner's complaint/request verbatim and, when provided, note the
  screenshot/reference.
- Write a **golden before/after**: exact visible elements, order, alignment,
  spacing, link text, clickability, and what must NOT change (pricing math,
  wording, unrelated screens or posts).
- List allowed files/surfaces; any extra file needs approval.
- If an unknown can change money, production posts, or owner-approved behavior,
  stop and ask the owner before coding.

## 2. Clean visual rules

- Reuse the project's existing design system/tokens/components; no one-off
  styles or random inline colors.
- Mobile-first: check narrow width, no overflow, no overlap, readable spacing.
- One clear hierarchy: primary action/price/product info first, secondary
  details grouped, generous whitespace, no clutter or duplicated lines.
- Keep Persian UI/content natural, short and human; no raw technical strings
  or debug text shown to customers/owner.
- Do not redesign adjacent parts while fixing one element; fix only the
  requested visual problem.

## 3. Persian/RTL and Telegram message rules

- Never rely on bidi placement for mixed Persian + `@username`/URL text.
  Render usernames and links as explicit clickable Markdown/HTML links
  (`[label](https://t.me/username)`) so order, spacing and clickability are
  deterministic.
- Put contact/footer lines on separate, clearly spaced lines; labels belong
  with their own link. Verify the exact rendered order with a real Telegram
  render or the same Markdown/HTML parser + entity check.
- Check escaping of Markdown/HTML special characters, caption length limits,
  line breaks, and that entities stay clickable after formatting.
- Keep channel posts and bot messages consistent; the production channel is
  never a test surface.

## 4. Mandatory verification (dev/test first)

1. Run targeted tests and the project's build/lint if present.
2. Render the **real output** on dev/test:
   - Web UI: open it in a browser on desktop and mobile width and capture
     before/after screenshots (full page or the exact region).
   - Telegram bot/product/channel post: render through the real formatting
     pipeline and preview in the dev/test channel or admin test chat (safe,
     non-production), or use the project's preview/screenshot mechanism; check
     RTL order, link clickability, spacing and line wrapping. Capture a
     screenshot or the exact preview message.
3. Attach evidence: before/after screenshots (or preview message link/ID),
   exact rendered text, test command + result. Mark anything not visually
   verified as `UNVERIFIED`.
4. Show the owner the dev preview and wait for explicit approval before
   production. After approval, deploy only the approved change and verify the
   live output again (read-only) before reporting done.

## 5. Worker handoff and done-criteria

- One visual change per worker; include the owner's words, screenshot/reference,
  golden before/after, allowed files, non-goals, and the exact dev preview
  command/channel.
- A worker is not done until it reports the rendered preview evidence and
  confirms clickability/order/spacing on dev. Passing unit tests alone is
  `UNVERIFIED`, not done.
- If the real render differs from the golden example, treat it as a
  contradiction: fix or stop and report; do not explain it away.
