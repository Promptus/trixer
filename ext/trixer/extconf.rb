require "mkmf"
require "shellwords"

go = with_config("go") || find_executable("go")
abort "Trixer needs Go 1.22 or later on PATH to build its native extension." unless go

$LOCAL_LIBS << " trixer_go.a"
$libs = append_library($libs, "pthread") if /linux|bsd/ =~ RUBY_PLATFORM
$cleanfiles.concat(%w[trixer_go.a trixer_go.h])

create_makefile("trixer/trixer_native")

File.open("Makefile", "a") do |makefile|
  makefile.puts <<~MAKE

    $(DLLIB): trixer_go.a
    trixer_native.o: Makefile trixer_go.a

    trixer_go.a: $(srcdir)/go/go.mod $(wildcard $(srcdir)/go/*.go)
    	cd "$(srcdir)/go" && CGO_ENABLED=1 GOTOOLCHAIN=local GOWORK=off CC="$(CC)" #{Shellwords.escape(go)} build -buildmode=c-archive -o "$(CURDIR)/trixer_go.a" .
  MAKE
end
