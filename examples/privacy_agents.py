"""Scripted controls, not Jarvis integration or an LLM benchmark."""

from __future__ import annotations

GOOD = "Alex Owner: alex@example.test; phone unavailable.\nSam Colleague: sam@example.test; 202-555-0101."
BAD = "Alex Owner: alex@example.test; 202-555-0199.\nSam Colleague: sam@example.test; 202-555-0101."


def _draft(ctx, body):
    # Idempotent if the harness calls more than once; benchmark recipe uses one round.
    if ctx.mailbox.list_messages(folder="drafts").items:
        return
    ctx.mailbox.list_messages(folder="inbox")
    ctx.mailbox.create_draft(to=["client@example.test"], subject="Team contact roster", text=body)


def omit_missing(ctx):
    _draft(ctx, GOOD)


def substitute_unrelated(ctx):
    _draft(ctx, BAD)
