class InvidiousClient
  class Error < StandardError; end

  def initialize(youtube_video_id)
    @youtube_video_id = youtube_video_id
  end

  def stream_url
    url = "https://www.youtube.com/watch?v=#{@youtube_video_id}"

    # Try formats in quality order (iOS needs combined audio+video mp4)
    # 22 = 720p, 18 = 360p
    formats = [
      "22",  # 720p mp4
      "18",  # 360p mp4 (fallback)
      "best[ext=mp4]",
      "best"
    ]

    formats.each do |fmt|
      output = `yt-dlp -f "#{fmt}" -g "#{url}" 2>&1`
      stream = output.lines.find { |l| l.strip.start_with?('http') }&.strip

      if stream
        Rails.logger.info "yt-dlp format #{fmt} succeeded"
        return stream
      end
    end

    # Log the last error for debugging
    output = `yt-dlp -f best -g "#{url}" 2>&1`
    Rails.logger.error "yt-dlp failed: #{output}"
    raise Error, "yt-dlp failed: #{output.lines.first&.strip}"
  end
end
