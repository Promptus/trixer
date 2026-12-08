require "json"
require "rbconfig"

module Trixer
  module Native
    def self.run(operation, input)
      pid = Process.pid
      @owner_pid ||= pid
      payload = JSON.generate(input)
      output = if @owner_pid == pid
        require "trixer/trixer_native" unless respond_to?(:call_go)
        call_go(operation, payload)
      else
        @connection = ForkConnection.new(pid) unless @connection&.pid == pid
        @connection.call(operation, payload)
      end
      JSON.parse(output)
    end

    # A fork inherits the loaded library but loses the Go runtime's other
    # threads. Start a fresh runtime on the first request made by that child.
    class ForkConnection
      WORKER = <<~RUBY.freeze
        native = Trixer.const_get(:Native)
        STDOUT.sync = true
        STDIN.each_line do |operation|
          payload = STDIN.gets
          break unless payload

          begin
            STDOUT.puts(native.call_go(operation.chomp, payload))
          rescue RuntimeError
            STDOUT.puts
          end
        end
      RUBY

      attr_reader :pid

      def initialize(pid)
        @pid = pid
        @lock = Mutex.new
      end

      def call(operation, payload)
        @lock.synchronize do
          @io ||= start_worker
          @io.puts(operation, payload)
          result = @io.gets
          raise EOFError, "Trixer's Go worker exited" unless result
          raise "Invalid request to Trixer's Go extension" if result == "\n"

          result
        rescue IOError, Errno::EPIPE
          @io&.close
          @io = nil
          raise
        end
      end

      private

      def start_worker
        extension = "trixer/trixer_native.#{RbConfig::CONFIG.fetch("DLEXT")}"
        path = $LOADED_FEATURES.find { |feature| feature.end_with?("/#{extension}") }
        IO.popen([RbConfig.ruby, "-r", path, "-e", WORKER], "r+").tap { |io| io.sync = true }
      end
    end

    private_constant :ForkConnection
  end

  private_constant :Native
end
