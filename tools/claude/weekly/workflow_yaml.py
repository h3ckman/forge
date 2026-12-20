# SPDX-License-Identifier: MPL-2.0
"""Just enough YAML to read GitHub workflow files, with the standard library only.

Handles block mappings and sequences, flow sequences and mappings ([a, b], {}), quoted and plain
scalars, comments, and block scalars (|, >), whose text is kept as a string. Scalars stay strings:
`on` is the key "on", not true. Anchors, aliases, tags and multi-document files aren't supported,
and raise YamlError, as does anything else it can't read, so a workflow is never half-read.
"""


class YamlError(ValueError):
    pass


def _strip_comment(text):
    quote = None
    for i, ch in enumerate(text):
        if quote:
            if ch == quote:
                quote = None
        elif ch in "'\"":
            quote = ch
        elif ch == "#" and (i == 0 or text[i - 1] in " \t"):
            return text[:i].rstrip()
    return text.rstrip()


def _depth(text):
    """Bracket depth outside quotes, for flow collections that span lines."""
    depth, quote = 0, None
    for ch in text:
        if quote:
            if ch == quote:
                quote = None
        elif ch in "'\"":
            quote = ch
        elif ch in "[{":
            depth += 1
        elif ch in "]}":
            depth -= 1
    return depth


def _split_key(text):
    """'key: value' -> (key, value); None when the line isn't a mapping entry."""
    quote, depth = None, 0
    for i, ch in enumerate(text):
        if quote:
            if ch == quote:
                quote = None
        elif ch in "'\"":
            quote = ch
        elif ch in "[{":
            depth += 1
        elif ch in "]}":
            depth -= 1
        elif ch == ":" and depth == 0 and (i + 1 == len(text) or text[i + 1] in " \t"):
            key = text[:i].strip()
            if not key or key.startswith(("[", "{")):
                return None
            return _scalar(key), text[i + 1:].strip()
    return None


def _scalar(text):
    text = text.strip()
    if len(text) >= 2 and text[0] == text[-1] and text[0] in "'\"":
        inner = text[1:-1]
        return inner.replace("''", "'") if text[0] == "'" else inner.replace('\\"', '"')
    if text[:1] in "&*!" or text == "<<":
        raise YamlError(f"unsupported YAML: {text}")
    return text


def _split_flow(inner):
    parts, quote, depth, start = [], None, 0, 0
    for i, ch in enumerate(inner):
        if quote:
            if ch == quote:
                quote = None
        elif ch in "'\"":
            quote = ch
        elif ch in "[{":
            depth += 1
        elif ch in "]}":
            depth -= 1
        elif ch == "," and depth == 0:
            parts.append(inner[start:i])
            start = i + 1
    parts.append(inner[start:])
    return [p.strip() for p in parts if p.strip()]


def _value(text):
    if text.startswith("["):
        if not text.endswith("]"):
            raise YamlError(f"unclosed flow sequence: {text}")
        return [_value(p) for p in _split_flow(text[1:-1])]
    if text.startswith("{"):
        if not text.endswith("}"):
            raise YamlError(f"unclosed flow mapping: {text}")
        out = {}
        for part in _split_flow(text[1:-1]):
            kv = _split_key(part) or (_scalar(part), "")
            out[kv[0]] = _value(kv[1]) if kv[1] else None
        return out
    return _scalar(text)


def _lines(text):
    """(indent, content, block-scalar text or None) per meaningful line."""
    raw = text.splitlines()
    out, i = [], 0
    while i < len(raw):
        line = raw[i].replace("\t", "    ")
        i += 1
        content = _strip_comment(line)
        if not content.strip() or content.strip() == "---":
            continue
        indent = len(content) - len(content.lstrip(" "))
        content = content.strip()
        if content.startswith("..."):
            break
        while _depth(content) > 0 and i < len(raw):
            content += " " + _strip_comment(raw[i]).strip()
            i += 1
        block = None
        tail = content.rsplit(" ", 1)[-1] if " " in content else content
        if tail[:1] in "|>" and set(tail[1:]) <= set("+-0123456789") and (content.endswith(": " + tail) or content == tail or content.endswith("- " + tail)):
            body = []
            while i < len(raw) and (not raw[i].strip() or len(raw[i]) - len(raw[i].lstrip(" ")) > indent):
                body.append(raw[i])
                i += 1
            block = "\n".join(body)
            content = content[: -len(tail)].rstrip()
        out.append([indent, content, block])
    return out


def loads(text):
    lines = _lines(text)
    if not lines:
        return None
    value, i = _block(lines, 0, lines[0][0])
    if i != len(lines):
        raise YamlError(f"unexpected indentation at: {lines[i][1]}")
    return value


def _is_item(content):
    return content == "-" or content.startswith("- ")


def _block(lines, i, indent):
    if _is_item(lines[i][1]):
        return _sequence(lines, i, indent)
    if _split_key(lines[i][1]) is None:
        # A plain scalar continued on more-indented lines, folded into one line.
        words = []
        while i < len(lines) and lines[i][0] >= indent:
            words.append(lines[i][1])
            i += 1
        return " ".join(words), i
    return _mapping(lines, i, indent)


def _child(lines, i, indent, block):
    """The value after 'key:' or '-' with nothing on its line."""
    if block is not None:
        return block, i
    if i < len(lines) and lines[i][0] > indent:
        return _block(lines, i, lines[i][0])
    return None, i


def _mapping(lines, i, indent):
    out = {}
    while i < len(lines) and lines[i][0] == indent and not _is_item(lines[i][1]):
        _, content, block = lines[i]
        kv = _split_key(content)
        if kv is None:
            raise YamlError(f"expected 'key: value', got: {content}")
        key, rest = kv
        i += 1
        if rest:
            out[key] = _value(rest)
        elif block is None and i < len(lines) and lines[i][0] == indent and _is_item(lines[i][1]):
            out[key], i = _sequence(lines, i, indent)
        else:
            out[key], i = _child(lines, i, indent, block)
    if i < len(lines) and lines[i][0] > indent:
        raise YamlError(f"unexpected indentation at: {lines[i][1]}")
    return out, i


def _sequence(lines, i, indent):
    out = []
    while i < len(lines) and lines[i][0] == indent and _is_item(lines[i][1]):
        _, content, block = lines[i]
        rest = content[1:].strip()
        if not rest:
            i += 1
            value, i = _child(lines, i, indent, block)
        elif rest[:1] not in "[{" and _split_key(rest) is not None:
            # A mapping that starts on the item's line: read it as if it began at its own column.
            column = indent + (len(content) - len(rest))
            lines[i] = [column, rest, block]
            value, i = _mapping(lines, i, column)
        else:
            i += 1
            value = block if block is not None else _value(rest)
        out.append(value)
    return out, i
