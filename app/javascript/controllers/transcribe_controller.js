import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["live", "server", "summary", "status"]
  static values = { createUrl: String }

  connect() {
    this.mediaRecorder = null
    this.audioChunks = []
    this.recognition = null
    this.pollInterval = null
  }

  async start(event) {
    event?.preventDefault()
    // UI
    document.getElementById("startBtn").disabled = true
    document.getElementById("stopBtn").disabled = false
    this.statusTarget.textContent = "starting..."

    // Start Web Speech API for live transcription (best-effort; Chrome)
    const SpeechRecognition = window.SpeechRecognition || window.webkitSpeechRecognition
    if (SpeechRecognition) {
      this.recognition = new SpeechRecognition()
      this.recognition.continuous = true
      this.recognition.interimResults = true
      this.recognition.onresult = (ev) => {
        let interim = ""
        let final = ""
        for (let i = 0; i < ev.results.length; i++) {
          let r = ev.results[i]
          if (r.isFinal) final += r[0].transcript
          else interim += r[0].transcript
        }
        this.liveTarget.textContent = final + " " + interim
      }
      this.recognition.onerror = (e) => { console.warn("SpeechRecognition error:", e) }
      try { this.recognition.start() } catch(e) { console.warn(e) }
    } else {
      this.liveTarget.textContent = "Live transcription not supported in this browser."
    }

    // Start MediaRecorder to capture audio
    try {
      const stream = await navigator.mediaDevices.getUserMedia({ audio: true })
      this.mediaRecorder = new MediaRecorder(stream)
      this.audioChunks = []
      this.mediaRecorder.ondataavailable = (e) => {
        if (e.data && e.data.size > 0) {
          this.audioChunks.push(e.data)
        }
      }
      this.mediaRecorder.start(1000) // timeslice
      this.statusTarget.textContent = "recording..."
    } catch (err) {
      console.error("getUserMedia error:", err)
      this.statusTarget.textContent = "microphone access denied."
    }
  }

  async stop(event) {
    event?.preventDefault()
    document.getElementById("startBtn").disabled = false
    document.getElementById("stopBtn").disabled = true
    this.statusTarget.textContent = "stopping..."

    if (this.recognition) {
      try { this.recognition.stop() } catch(e) {}
    }

    if (this.mediaRecorder) {
      this.mediaRecorder.stop()
      // wait briefly for dataavailable events
      await new Promise(res => setTimeout(res, 500))
      const blob = new Blob(this.audioChunks, { type: this.mediaRecorder.mimeType || "audio/webm" })
      // Show the last live transcription as immediate server transcription fallback
      const clientText = this.liveTarget.textContent || ""
      this.serverTarget.textContent = "(sending to server...)"

      // Upload to server
      const formData = new FormData()
      formData.append("transcription[audio]", blob, "recording.webm")
      formData.append("raw_text", clientText) // optional

      try {
        const res = await fetch(this.createUrlValue, {
          method: "POST",
          body: formData,
          headers: { /* CSRF not included - adjust for production */ }
        })
        if (!res.ok) throw new Error("Upload failed")
        const json = await res.json()
        const id = json.id
        this.statusTarget.textContent = "uploaded; id="+id
        // Poll for result
        this.pollForResult(id)
      } catch (err) {
        console.error("Upload error", err)
        this.statusTarget.textContent = "upload failed"
      }
    }
  }

  async pollForResult(id) {
    const url = `/summary/${id}`
    this.statusTarget.textContent = "processing on server..."
    this.serverTarget.textContent = "(waiting for server transcription...)"

    const attempt = async () => {
      try {
        const r = await fetch(url)
        if (!r.ok) throw new Error("fetch failed")
        const data = await r.json()
        if (data.status === "done" && (data.raw_text || data.summary)) {
          this.serverTarget.textContent = data.raw_text || "(no text)"
          this.summaryTarget.textContent = data.summary || "(no summary)"
          this.statusTarget.textContent = "done"
          clearInterval(this.pollInterval)
          this.pollInterval = null
        } else if (data.status === "failed") {
          this.serverTarget.textContent = "(processing failed on server)"
          this.statusTarget.textContent = "failed"
          clearInterval(this.pollInterval)
          this.pollInterval = null
        } else {
          // still processing - keep polling
          this.statusTarget.textContent = "processing on server..."
        }
      } catch (err) {
        console.error("poll error", err)
        this.statusTarget.textContent = "server error while polling"
        clearInterval(this.pollInterval)
        this.pollInterval = null
      }
    }

    // start polling every 2 seconds
    this.pollInterval = setInterval(attempt, 2000)
    // call immediately
    attempt()
  }
}
