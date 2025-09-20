class TranscriptionProcessingJob < ApplicationJob
  queue_as :default

  def perform(transcription_id)
    transcription = Transcription.find(transcription_id)
    transcription.update!(status: 'processing')

    begin
      if transcription.audio.attached?
        # Write blob to tempfile
        tmp = Tempfile.new(['audio', File.extname(transcription.audio.filename.to_s)])
        tmp.binmode
        tmp.write(transcription.audio.download)
        tmp.rewind
        
        text = TranscriptionService.transcribe(tmp.path)
        tmp.close!
      elsif transcription.raw_text.present?
        text = transcription.raw_text
      else
        text = ""
      end

      transcription.update!(raw_text: text || "")
      
      # Summarize
      summary = SummarizationService.summarize(transcription.raw_text || "")
      transcription.update!(summary: summary || "", status: 'done')
    rescue => e
      transcription.update!(status: 'failed')
      Rails.logger.error("TranscriptionProcessingJob failed: #{e.message}\n#{e.backtrace.join("\n")}")
      raise
    end
  end
end
