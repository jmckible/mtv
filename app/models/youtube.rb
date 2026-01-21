module YouTube
  def self.parse_duration(iso8601)
    return 0 unless iso8601

    match = iso8601.match(/PT(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?/)
    return 0 unless match

    (match[1].to_i * 3600) + (match[2].to_i * 60) + match[3].to_i
  end

  def self.best_thumbnail(thumbnails)
    %w[maxres high medium default].each do |size|
      return thumbnails[size]['url'] if thumbnails[size]
    end
    nil
  end
end
