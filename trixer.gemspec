
lib = File.expand_path("../lib", __FILE__)
$LOAD_PATH.unshift(lib) unless $LOAD_PATH.include?(lib)
require "trixer/version"

Gem::Specification.new do |spec|
  spec.name          = "trixer"
  spec.version       = Trixer::VERSION
  spec.authors       = ["Lars Kuhnt"]
  spec.email         = ["lars.kuhnt@gmail.com"]

  spec.summary       = %q{Matrix operations.}
  spec.description   = %q{Matrix operations.}
  spec.homepage      = "https://github.com/Promptus/trixer"
  spec.license       = "MIT"

  spec.files         = Dir.chdir(__dir__) do
    Dir["lib/**/*.rb", "ext/trixer/*.{rb,c}", "ext/trixer/go/{go.mod,*.go}",
        "exe/*", "README.md", "LICENSE.txt", "CODE_OF_CONDUCT.md"]
  end
  spec.bindir        = "exe"
  spec.executables   = spec.files.grep(%r{^exe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]
  spec.extensions    = ["ext/trixer/extconf.rb"]

  spec.add_development_dependency "rake", ">= 12.3.3"
  spec.add_development_dependency "rspec", "~> 3.0"
  spec.add_development_dependency "byebug"
end
