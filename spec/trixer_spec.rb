require "timeout"

RSpec.describe Trixer do
  it "has a version number" do
    expect(Trixer::VERSION).not_to be nil
  end

  it "can use the native extension in a child after the parent has called it" do
    skip "fork is unavailable" unless Process.respond_to?(:fork)

    links = { a: [:b], b: [:c], c: [] }
    expected = [[:a, :b], [:b, :c], [:a, :b, :c]]
    expect(Trixer::Combinator.combinations(adjacency_list: links)).to eq(expected)

    pid = fork do
      2.times do
        exit! 1 unless Trixer::Combinator.combinations(adjacency_list: links) == expected
      end
      exit! 0
    end
    _, status = Timeout.timeout(10) { Process.wait2(pid) }
    expect(status.success?).to eq(true)
  ensure
    if pid && !status
      Process.kill("KILL", pid)
      Process.wait(pid)
    end
  end
end
