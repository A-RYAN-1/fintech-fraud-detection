# Traces of the AI analyst (docs/analyst-tracing.md). They go to the JSON log where it is on, and to any OpenTelemetry
# backend named by OTEL_EXPORTER_OTLP_ENDPOINT. With neither, the tracing calls do nothing.
Rails.application.config.after_initialize do
  export = OpenTelemetry::SDK::Trace::Export
  processors = []
  processors << export::SimpleSpanProcessor.new(SpanLog.new) if Rails.env.production? || ENV["LOG_FORMAT"] == "json"
  processors << export::BatchSpanProcessor.new(OpenTelemetry::Exporter::OTLP::Exporter.new) if ENV["OTEL_EXPORTER_OTLP_ENDPOINT"].present?

  if processors.any?
    OpenTelemetry::SDK.configure do |config|
      config.service_name = "sentrix-api"
      processors.each { |processor| config.add_span_processor(processor) }
    end
  end
end
