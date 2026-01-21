class YoutubeDescriptionParser
  # Quote characters: straight quotes, curly quotes (U+201C, U+201D, U+2018, U+2019)
  QUOTES = %{""\u201C\u201D''\u2018\u2019}

  ALBUM_PATTERNS = [
    /(?:from|off)\s+(?:the\s+)?(?:album|record|ep|lp)\s+[#{QUOTES}]([^#{QUOTES}]+)[#{QUOTES}]/i,
    /(?:album|record|ep|lp)\s*[:]\s*[#{QUOTES}]?([^#{QUOTES}\n]+)[#{QUOTES}]?/i,
    /\u2117\s*\d{4}\s+(.+?)(?:\s*\/|\s*$)/i,  # Phonogram symbol (℗)
  ].freeze

  DIRECTOR_PATTERNS = [
    /(?:directed|director)\s+(?:by\s+)?[:\s]*([^\n()]+?)(?:\s*\(|$|\n)/i,
    /(?:video|film)\s+(?:directed\s+)?by\s*[:\s]*([^\n()]+?)(?:\s*\(|$|\n)/i,
    /^director\s*[-:]\s*([^\n]+)/im,  # "Director- Name" or "Director: Name" at line start
    /directed(?:\/\w+)*\s+by\s+([^\n()]+?)(?:\s*\(|$|\n)/i,  # "shot/directed/edited by"
  ].freeze

  DIRECTOR_EXCLUDES = [
    /director of photography/i,
    /art director/i,
    /music director/i,
    /creative director/i,
  ].freeze

  def initialize(description)
    @description = description.to_s
  end

  def parse
    {
      album: extract_album,
      director: extract_director
    }
  end

  private

  def extract_album
    ALBUM_PATTERNS.each do |pattern|
      match = @description.match(pattern)
      return clean_value(match[1]) if match
    end
    nil
  end

  def extract_director
    # Find all potential director mentions
    @description.each_line do |line|
      next if DIRECTOR_EXCLUDES.any? { |pattern| line.match?(pattern) }

      DIRECTOR_PATTERNS.each do |pattern|
        match = line.match(pattern)
        return clean_value(match[1]) if match
      end
    end
    nil
  end

  def clean_value(value)
    return nil if value.blank?
    value.strip.gsub(/\s+/, " ")
  end
end
