module ReplyClassification
  AFFIRMATIVE = /\A(?:yes|yeah|ya|sí|si)[!.]*\z/i
  AFFIRMATIVE_LEAD = /\A(?:yes|yeah|ya|sí|si)(?:[[:space:][:punct:]]|\z)/i
  DECLINE = /\Ano(?:,\s+i (?:can't|cannot) make it)?[!.]*\z/i
  CALL_REQUEST = /\b(?:call me|llámame|llamame)\b/i

  def self.call(text)
    text = text.to_s.strip
    return :affirmative if AFFIRMATIVE.match?(text)
    return :decline if DECLINE.match?(text)
    return :call_request if affirmative_lead?(text) && CALL_REQUEST.match?(text)

    :review
  end

  def self.affirmative_lead?(text)
    AFFIRMATIVE_LEAD.match?(text.to_s.strip)
  end
end
