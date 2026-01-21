module YouTube
  module Stream
    class Error < StandardError; end

    FORMATS = [
      '22',                # 720p mp4
      '18',                # 360p mp4 (fallback)
      'best[ext=mp4]',
      'best'
    ].freeze

    def self.url(video_id)
      youtube_url = "https://www.youtube.com/watch?v=#{video_id}"

      FORMATS.each do |fmt|
        output = `yt-dlp -f "#{fmt}" -g "#{youtube_url}" 2>&1`
        stream = output.lines.find { |l| l.strip.start_with?('http') }&.strip

        if stream
          Rails.logger.info "yt-dlp format #{fmt} succeeded"
          return stream
        end
      end

      output = `yt-dlp -f best -g "#{youtube_url}" 2>&1`
      Rails.logger.error "yt-dlp failed: #{output}"
      raise Error, "yt-dlp failed: #{output.lines.first&.strip}"
    end
  end
end
