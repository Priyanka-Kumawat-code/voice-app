class TranscriptionService
  def self.transcribe(file_path)
    client = OpenAI::Client.new
    model  = ENV.fetch("OPENAI_WHISPER_MODEL", "whisper-1")

    file = File.open(file_path, "rb")
    resp = client.audio.transcriptions.create(
        model: model,
        file: file
    )
    
    resp["text"].to_s
  rescue => e
    Rails.logger.error("TranscriptionService error: #{e.message}")
    ""
  end
end
