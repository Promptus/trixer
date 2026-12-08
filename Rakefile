require "bundler/gem_tasks"
require "rake/clean"
require "rspec/core/rake_task"

extension_dir = "ext/trixer"
extension_name = "trixer_native.#{RbConfig::CONFIG.fetch("DLEXT")}"
extension = File.join("lib/trixer", extension_name)
sources = FileList["#{extension_dir}/*.{rb,c}", "#{extension_dir}/go/{go.mod,*.go}"]

file extension => sources do
  Dir.chdir(extension_dir) do
    ruby "extconf.rb"
    sh(RbConfig::CONFIG["MAKE"] || "make")
  end
  cp File.join(extension_dir, extension_name), extension
end

desc "Build the native extension"
task :compile => extension
CLEAN.include(extension, "#{extension_dir}/{Makefile,mkmf.log,*.o,#{extension_name},trixer_go.a,trixer_go.h}")

RSpec::Core::RakeTask.new(:spec)
task :spec => :compile

task :default => :spec
