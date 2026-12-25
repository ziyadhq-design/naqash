[العربية](README.md)

# naqash

A Claude Code skill that has Claude discuss your question with Codex (ChatGPT) and gives you the result. You don't copy anything between the two. *Naqash* (نقاش) is Arabic for discussion.

You start it yourself each time. Claude never runs it on its own:

```
/naqash Should I lease a car or buy a used one for two years?
```

## What it does

**Discussion.** Claude writes down its own opinion before it sees Codex's. It then compares the two, checks the claims that matter and sends the disagreements back for Codex to defend or withdraw. There are at most two reply rounds. You see both opinions, who changed their mind and why, and what is still disputed.

**Messages.** For emails, WhatsApp, posts and newsletters. Claude settles the points and the tone, ChatGPT writes the text, and Claude removes phrases that read like AI. It never sends anything for you.

**Images.** Claude writes the prompt, ChatGPT generates the image, and Claude checks it.

The skill's instructions are written in Arabic, but it answers in the language of your question.

## Requirements

- Claude Code
- Codex CLI, signed in with your own ChatGPT account
- bash: included on macOS and Linux, and comes with Git for Windows

```bash
npm install -g @openai/codex
```

```bash
codex login
```

## Install

Copy this repository's URL from the Code button and use it in place of `REPO_URL`:

```bash
git clone REPO_URL ~/.claude/skills/naqash
```

Or download the ZIP and put the files in `~/.claude/skills/naqash/`, with `SKILL.md` directly inside. Then open a new Claude Code session.

## Choosing the model

The first word after the command picks the Codex model:

| First word | Model |
|---|---|
| none | `gpt-6.2-sol` |
| strong / stark / قوي | `gpt-6.3-astra` |
| fast / schnell / سريع | `gpt-6-luna` |

If your account doesn't have the model, the skill tells you and does not switch. You can change the names in `SKILL.md`.

## Examples

```
/naqash fast Is a hot dog a sandwich?
/naqash Write an email to my landlord: heating broken since Monday, needs fixing this week
/naqash An image of Arabic coffee and dates on a wooden table by a window
```

## Before you use it

- **Usage:** every request uses both your Claude and your ChatGPT allowance. The reasoning effort comes from your Codex settings.
- **Privacy:** your question and its context go to OpenAI through Codex. The skill tells Claude to leave out passwords and keys, and to ask you first if something looks confidential. Those are instructions to a model, not a technical barrier, so leave out anything you don't want sent.
- **Your files:** Codex runs in `read-only` mode. That limits its shell commands, but may not limit Codex plugins you have enabled, such as a browser.
- **AI detectors:** the style lists help the text read naturally. They don't guarantee any detector result.

## What has been tested

macOS with Codex CLI 0.179.0 and `gpt-6-luna`: discussions in Arabic, German and English, one WhatsApp message, and generating an image. Windows, Linux and the other two models have not been tested.

The skill includes a workaround for error `0xC0070005` on Windows. It is untested too.

## Sources and licence

Sources are in [SOURCES.md](SOURCES.md). The licence is MIT, except for the style lists in `references/avoid/`, which are CC BY-SA 4.0.
