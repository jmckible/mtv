require 'open3'

class VideoProcessor
  # Store in public for direct static serving (supports range requests)
  STORAGE_DIR = Rails.root.join("public", "videos")

  class Error < StandardError; end

  def initialize(video)
    @video = video
  end

  def process!
    return @video.processed_path if @video.processed_path.present? && File.exist?(output_path)

    FileUtils.mkdir_p(STORAGE_DIR)

    # Get source URL
    source_url = InvidiousClient.new(@video.youtube_video_id).stream_url

    # Build ffmpeg command
    cmd = build_ffmpeg_command(source_url)
    Rails.logger.info "Processing video #{@video.id}: #{cmd.join(' ')}"

    # Run ffmpeg
    output, status = Open3.capture2e(*cmd)

    unless status.success?
      Rails.logger.error "ffmpeg failed: #{output}"
      raise Error, "ffmpeg failed: #{output.lines.first}"
    end

    # Update video record
    @video.update!(processed_path: output_filename)
    output_path
  end

  def output_path
    STORAGE_DIR.join(output_filename)
  end

  def output_filename
    "#{@video.id}.mp4"
  end

  private

  def build_ffmpeg_command(source_url)
    [
      "ffmpeg",
      "-y",  # Overwrite output
      "-i", source_url,
      "-vf", build_drawtext_filter,
      "-c:v", "libx264",
      "-preset", "medium",
      "-crf", "23",
      "-c:a", "aac",
      "-b:a", "128k",
      "-movflags", "+faststart",
      output_path.to_s
    ]
  end

  def build_drawtext_filter
    filters = []
    duration = @video.duration_seconds || 0
    end_start = [duration - 10, 0].max  # Show chyron last 10 seconds

    artist_text = escape_text(@video.artist || "")
    title_text = escape_text(@video.title)
    album_text = escape_text(@video.album || "")

    # Font sizes relative to video height (h)
    artist_size = "h/18"   # ~40px at 720p
    title_size = "h/22"    # ~33px at 720p
    album_size = "h/26"    # ~28px at 720p

    # Position from bottom
    artist_y = "h-h/4.5"   # Artist at top
    title_y = "h-h/6"      # Title below artist
    album_y = "h-h/9"      # Album at bottom

    # Start chyron (first 5 seconds)
    add_chyron_filters(filters, artist_text, title_text, album_text,
                       artist_y, title_y, album_y,
                       artist_size, title_size, album_size,
                       "between(t,0,5)")

    # End chyron (last 10 seconds) - only if we know duration
    if duration > 15
      add_chyron_filters(filters, artist_text, title_text, album_text,
                         artist_y, title_y, album_y,
                         artist_size, title_size, album_size,
                         "gte(t,#{end_start})")
    end

    filters.join(",")
  end

  def add_chyron_filters(filters, artist, title, album, artist_y, title_y, album_y, artist_size, title_size, album_size, enable)
    if artist.present?
      filters << drawtext_filter(artist, y: artist_y, fontsize: artist_size, enable: enable)
    end
    if title.present?
      filters << drawtext_filter(title, y: title_y, fontsize: title_size, enable: enable, quotes: true)
    end
    if album.present?
      filters << drawtext_filter(album, y: album_y, fontsize: album_size, enable: enable, italic: true)
    end
  end

  def drawtext_filter(text, y:, fontsize:, enable:, quotes: false, italic: false)
    display_text = quotes ? "\"#{text}\"" : text

    parts = [
      "drawtext=text='#{display_text}'",
      "fontsize=#{fontsize}",
      "fontcolor=white",
      "borderw=2",
      "bordercolor=black",
      "x=40",
      "y=#{y}",
      "enable='#{enable}'"
    ]

    # Note: italic requires a font that supports it; falling back to regular if not available
    parts << "fontfile=/usr/share/fonts/TTF/DejaVuSans-Oblique.ttf" if italic && File.exist?("/usr/share/fonts/TTF/DejaVuSans-Oblique.ttf")

    parts.join(":")
  end

  def escape_text(text)
    # Escape special characters for ffmpeg drawtext
    # Replace apostrophes with Unicode right single quote to avoid escaping issues
    text.to_s
        .gsub("'", "\u2019")  # Replace ' with ' (right single quotation mark)
        .gsub("\\", "\\\\\\\\")
        .gsub(":", "\\:")
        .gsub("%", "\\%")
  end
end
