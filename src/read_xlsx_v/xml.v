// A small XML parser, sufficient for the files inside an .xlsx workbook.
//
// Based on https://github.com/fanlia/read_xlsx_v, commit 10be4a0.
// Copyright (c) 2023 fanlia, MIT License. See THIRD_PARTY_NOTICES.md.
module read_xlsx_v

struct Parser {
	source string

mut:
	index int
}

struct XMLParser {
	Parser

pub mut:
	parent_indexes []int = [-1]
	level          int
	tags           []&Tag
}

struct Tag {
pub:
	name          string
	attributes    map[string]string
	is_close      bool
	is_self_close bool

pub mut:
	parent_index int = -1
	level        int
	text         string
	children     []&Tag
	parent       &Tag = unsafe { nil }
}

struct TagParser {
	Parser
}

// is_space checks if the given rune represents a space character.
fn is_space(r rune) bool {
	return u8(r).is_space()
}

// skip_whitespace advances the parser's position past consecutive whitespace characters.
fn (mut p Parser) skip_whitespace() {
	for p.match_char(is_space, true) {
	}
}

// parse_until parses the input string until a specified condition is met and returns the parsed substring.
fn (mut p Parser) parse_until(predict fn (rune) bool) string {
	start := p.index
	for p.match_char(predict, true) {
	}

	return p.source[start..p.index]
}

// is_char checks if the current character in the parsed string matches a specified character.
fn (mut p Parser) is_char(ch rune, advance bool) bool {
	return p.match_char(fn [ch] (r rune) bool { return ch == r }, advance)
}

// match_char checks if the current character in the parsed string satisfies a specified condition.
fn (mut p Parser) match_char(predict fn (rune) bool, advance bool) bool {
	if ch, index := p.peek_char() {
		if predict(ch) {
			if advance {
				p.index = index
			}
			return true
		}
		return false
	} else {
		return false
	}
}

// next_char retrieves the next character in the parsed string without advancing the parser's position.
fn (mut p Parser) next_char() ?rune {
	if ch, index := p.peek_char() {
		p.index = index

		return ch
	} else {
		return none
	}
}

// peek_char looks at the current character in the parsed string without advancing the parser's position.
fn (mut p Parser) peek_char() ?(rune, int) {
	if p.index >= p.source.len {
		return none
	}

	start := p.index
	char_len := utf8_char_len(unsafe { p.source.str[start] })

	end := if p.source.len - 1 >= p.index + char_len { p.index + char_len } else { p.source.len }

	r := unsafe { p.source[start..end] }
	ch := r.utf32_code()

	return ch, end
}

// XMLParser.new creates a new XMLParser object and parses the provided XML source.
fn XMLParser.new(source string) []&Tag {
	mut parser := XMLParser{
		source: source
	}

	parser.parse()

	return parser.tags
}

// parse reads every tag into a flat list, then links parents and children.
fn (mut p XMLParser) parse() {
	for p.parse_tag() {
	}

	for i, tag in p.tags {
		if tag.parent_index > -1 {
			mut parent := p.tags[tag.parent_index]

			parent.children << tag
			p.tags[i].parent = parent
		}
	}
}

// parse_tag parses an XML tag from the current position in the parser's source.
fn (mut p XMLParser) parse_tag() bool {
	p.skip_whitespace()
	start := p.index

	if ch := p.next_char() {
		match ch {
			`<` {
				for p.match_char(fn (r rune) bool { return r != `>` }, true) {
				}

				p.next_char()

				tag_source := p.source[start..p.index]
				mut tag := Tag.new(tag_source)

				if tag.is_close {
					p.level -= 1
					p.parent_indexes.delete_last()
				} else if tag.is_self_close {
					tag.level = p.level
					tag.parent_index = p.parent_indexes.last()
					p.tags << tag
				} else {
					tag.level = p.level
					tag.parent_index = p.parent_indexes.last()
					p.tags << tag
					p.level += 1
					p.parent_indexes << p.tags.len - 1
				}
			}
			else {
				for p.match_char(fn (r rune) bool { return r != `<` }, true) {
				}

				text := p.source[start..p.index].trim_space()

				tag := &Tag{
					name:         '#text'
					text:         text
					parent_index: p.parent_indexes.last()
					level:        p.level
				}

				p.tags << tag
			}
		}
		return true
	} else {
		return false
	}
}

// text retrieves the text content of the tag.
fn (tag &Tag) text() string {
	if tag.name == '#text' {
		return tag.text
	} else {
		return tag.children.map(it.text()).join('')
	}
}

// Tag.new creates a new Tag object by parsing the provided tag source.
fn Tag.new(source string) &Tag {
	mut parser := TagParser{ source: source }

	return parser.parse()
}

// parse_is_close checks if the current character in the parser's source is the closing character '/'.
fn (mut p TagParser) parse_is_close() bool {
	return p.is_char(`/`, true)
}

// parse_name extracts the name of an XML tag from the parser's source.
fn (mut p TagParser) parse_name() string {
	name := p.parse_until(fn (r rune) bool { return !is_space(r) && r != `/` && r != `>` })

	return name
}

// parse_attributes parses attributes of an XML tag from the parser's source.
fn (mut p TagParser) parse_attributes() map[string]string {
	mut attributes := map[string]string{}

	for p.match_char(fn (r rune) bool { return r != `>` }, false) {
		p.skip_whitespace()

		if p.match_char(fn (r rune) bool { return r == `>` || r == `/` || r == `?` }, false) {
			break
		}

		key := p.parse_until(fn (r rune) bool { return r != `=` })
		p.next_char()

		p.skip_whitespace()
		p.next_char()

		value := p.parse_until(fn (r rune) bool { return r != `"` })
		p.next_char()

		attributes[key] = value
	}

	return attributes
}

// parse_is_self_close checks if the current character in the parser's source is '/' or '?'.
fn (mut p TagParser) parse_is_self_close() bool {
	return p.is_char(`/`, true) || p.is_char(`?`, true)
}

// parse parses an XML tag from the parser's source.
fn (mut p TagParser) parse() &Tag {
	p.next_char()
	is_close := p.parse_is_close()

	name := p.parse_name()
	attributes := p.parse_attributes()

	is_self_close := p.parse_is_self_close()
	p.next_char()

	return &Tag{
		name:          name
		attributes:    attributes
		is_close:      is_close
		is_self_close: is_self_close
	}
}
