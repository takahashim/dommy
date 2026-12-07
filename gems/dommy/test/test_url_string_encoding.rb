# frozen_string_literal: true

require_relative "test_helper"

# The URL API takes USVStrings. A Ruby caller can hand it a String in any
# encoding, which is read as the text it holds (Internal::UrlParser.usv):
# transcoded to UTF-8, a binary String read as UTF-8, and an invalid byte
# sequence replaced with U+FFFD. HTML's encoding-parse (the `encoding:`
# argument) is a different thing: it chooses the query's output encoding.
class TestUrlStringEncoding < Minitest::Test
  A = "%E3%81%82" # "あ" in UTF-8

  def url(input, base = nil) = Dommy::URL.new(input, base)

  def test_other_encodings_are_transcoded
    assert_equal "http://h/#{A}?#{A}##{A}", url("http://h/あ?あ#あ".encode("Shift_JIS")).href
    assert_equal "http://h/#{A}", url("http://h/あ".encode("UTF-16LE")).href
    assert_equal "http://h/#{A}", url("http://h/あ".encode("EUC-JP")).href
  end

  def test_binary_is_read_as_utf8
    assert_equal "http://h/#{A}", url("http://h/あ".b).href
  end

  def test_invalid_bytes_become_replacement_characters
    assert_equal "http://h/%EF%BF%BD", url("http://h/\xFF".dup.force_encoding("UTF-8")).href
    assert_equal "http://h/%EF%BF%BD", url("http://h/\x82".dup.force_encoding("Shift_JIS")).href
  end

  def test_base_is_transcoded
    assert_equal "http://h/#{A}/x", url("x", "http://h/あ/".encode("Shift_JIS")).href
  end

  def test_setters_transcode
    u = url("http://h/")
    u.pathname = "/あ".encode("Shift_JIS")
    u.search = "?あ".encode("UTF-16LE")
    u.hash = "#あ".encode("Shift_JIS")
    u.username = "あ".encode("Shift_JIS")
    u.hostname = "日本".encode("Shift_JIS")
    assert_equal "http://#{A}@xn--wgv71a/#{A}?#{A}##{A}", u.href
  end

  def test_search_params_transcode
    params = Dommy::URLSearchParams.new("a=あ".encode("Shift_JIS"))
    params.append("b".encode("UTF-16LE"), "い".encode("UTF-16LE"))
    assert_equal "a=#{A}&b=%E3%81%84", params.to_s
    assert_equal "い", params.get("b")
  end

  # The output encoding still applies: the text is read first, then the query
  # is encoded in the document's encoding.
  def test_encoding_parse_still_chooses_the_query_encoding
    record = Dommy::Internal::UrlParser.parse("http://h/?あ".encode("Shift_JIS"), nil, encoding: "Shift_JIS")
    assert_equal "http://h/?%82%A0", Dommy::Internal::UrlParser.serialize(record)
  end

  def test_utf8_input_is_returned_as_is
    input = "http://h/あ"
    assert_same input, Dommy::Internal::UrlParser.usv(input)
  end
end
