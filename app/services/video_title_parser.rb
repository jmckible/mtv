class VideoTitleParser
  DASH_PATTERN = /\s+[-–—]\s+/
  QUOTED_TITLE_PATTERN = /\A["'](.+?)["']/

  # Patterns to remove from song titles
  REMOVABLE_PATTERNS = [
    /\s*\[(?:official\s*)?(?:music\s*)?video\]/i,
    /\s*\[(?:official\s*)?(?:lyric\s*)?video\]/i,
    /\s*\[(?:official\s*)?audio\]/i,
    /\s*\[visualizer\]/i,
    /\s*\[lyrics?\]/i,
    /\s*\[(?:hd|hq|4k)\]/i,
    /\s*\[\d{4}(?:\s*remaster(?:ed)?)?\]/i,
    /\s*\[remaster(?:ed)?\]/i,
    /\s*\((?:official\s*)?(?:music\s*)?video\)/i,
    /\s*\((?:official\s*)?(?:lyric\s*)?video\)/i,
    /\s*\((?:official\s*)?audio\)/i,
    /\s*\(visualizer\)/i,
    /\s*\(lyrics?\)/i,
    /\s*\((?:hd|hq|4k)\)/i,
    /\s*\(\d{4}(?:\s*remaster(?:ed)?)?\)/i,
    /\s*\(remaster(?:ed)?\)/i
  ]

  def initialize(video_title, channel_name)
    @raw_title = video_title
    @channel_name = clean_channel_name(channel_name)
  end

  def parse
    { artist: extract_artist, title: extract_title }
  end

  private

  def clean_channel_name(name)
    return nil unless name

    name
      .gsub(/ - Topic\z/, "")
      .gsub(/VEVO\z/i, "")
      .strip
  end

  def extract_artist
    return @channel_name unless title_has_dash?

    title_artist = @raw_title.split(DASH_PATTERN, 2).first.strip

    # If title artist matches channel name (case-insensitive), use channel name formatting
    if @channel_name && title_artist.downcase == @channel_name.downcase
      @channel_name
    else
      title_artist
    end
  end

  def extract_title
    raw_song = extract_raw_song_portion
    clean_song_title(raw_song)
  end

  def title_has_dash?
    @raw_title.match?(DASH_PATTERN)
  end

  def extract_raw_song_portion
    if title_has_dash?
      # Take everything after the first dash separator
      @raw_title.split(DASH_PATTERN, 2).last
    else
      @raw_title
    end
  end

  def clean_song_title(raw_song)
    # Handle quoted titles first
    if raw_song.match(QUOTED_TITLE_PATTERN)
      song = extract_quoted_title(raw_song)
    else
      song = raw_song.dup
    end

    # Strip removable patterns
    REMOVABLE_PATTERNS.each { |pattern| song.gsub!(pattern, "") }

    song.strip
  end

  def extract_quoted_title(raw_song)
    match = raw_song.match(QUOTED_TITLE_PATTERN)
    return raw_song unless match

    quoted_content = match[1]

    # Check for feat. after the closing quote that should be preserved
    after_quote = raw_song[match.end(0)..]
    feat_match = after_quote&.match(/\A\s*(\((?:feat\.?|ft\.?|featuring|with)\s+[^)]+\))/i)

    if feat_match
      "#{quoted_content} #{feat_match[1]}"
    else
      quoted_content
    end
  end
end
