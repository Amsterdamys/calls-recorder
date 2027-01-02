#!/usr/bin/env python3
"""Claude Code hook for this project: the aws command runs only with the profile "app-updates".

The owner's other AWS profiles on this computer are for their work and must never be used from
here, not even by a call that names no profile. The hook also keeps Claude from confirming the
AWS account in the owner's place (tool/storage.sh trust, ~/.config/call-recorder/aws-account).
The release scripts have their own check of the account; this one is for commands typed by Claude.
"""
import json
import re
import sys

PROFILE = 'app-updates'
# Words that run the word after them.
RUNNERS = {'env', 'exec', 'sudo', 'time', 'nohup', 'xargs', 'builtin', 'nice', 'eval', 'command', 'caffeinate'}
SETTINGS = r'\bAWS_(PROFILE|DEFAULT_PROFILE|ACCESS_KEY_ID|SECRET_ACCESS_KEY|SESSION_TOKEN|CONFIG_FILE|SHARED_CREDENTIALS_FILE|ROLE_ARN)\s*='
ACCOUNT_FILE = 'call-recorder/aws-account'


def is_aws(word):
    return word == 'aws' or word.endswith('/aws')


def aws_calls(command):
    """The pieces of the command that run aws. Quotes split too: bash -c "aws ..." is a call."""
    for piece in re.split(r'[;&|()`\n"\']|\$\(', command):
        words = piece.split()
        while words and re.fullmatch(r'[A-Za-z_][A-Za-z0-9_]*=.*', words[0]):
            words.pop(0)
        if not words:
            continue
        if is_aws(words[0]):
            yield piece
        elif words[0] in RUNNERS and any(is_aws(w) for w in words[1:]):
            if words[0] == 'command' and len(words) > 1 and words[1] in ('-v', '-V'):
                continue
            yield piece


def why_not(tool, given):
    if tool in ('Write', 'Edit'):
        if ACCOUNT_FILE in given.get('file_path', ''):
            return 'Only the owner confirms the AWS account: they run tool/storage.sh trust in a terminal.'
        return None
    command = given.get('command', '')
    if ACCOUNT_FILE in command or re.search(r'storage\.sh\s+trust', command):
        return 'Only the owner confirms the AWS account: they run tool/storage.sh trust in a terminal.'
    calls = list(aws_calls(command))
    if calls and re.search(SETTINGS, command):
        return 'In this project aws takes its account from --profile %s alone, not from AWS_* variables.' % PROFILE
    for call in calls:
        profiles = re.findall(r'--profile[=\s]+(\S+)', call)
        if profiles != [PROFILE]:
            return ('In this project every aws call must carry --profile %s, once and with no other profile. '
                    "The other profiles on this computer are the owner's work accounts." % PROFILE)
    return None


def main():
    raw = sys.stdin.read()
    try:
        event = json.loads(raw)
        reason = why_not(event.get('tool_name', ''), event.get('tool_input') or {})
    except Exception as error:  # A hook that cannot read its input stops what might be an aws call.
        reason = 'The AWS hook could not read this call (%s).' % error if 'aws' in raw else None
    if reason:
        print(json.dumps({'hookSpecificOutput': {
            'hookEventName': 'PreToolUse', 'permissionDecision': 'deny', 'permissionDecisionReason': reason}}))


main()
