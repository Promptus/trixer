# Trixer

Trixer builds adjacency matrices, enumerates connected groups, and assigns bookings to places across time slots. The Ruby gem builds a native extension backed by Go.

## Installation

Building the gem requires CRuby with development headers, Go 1.22 or later on `PATH`, a C compiler, and Make. RubyGems compiles and links the extension during installation.

Add Trixer to your application's Gemfile and run `bundle install`.

```ruby
gem 'trixer'
```

You can also run `gem install trixer`.

The installed gem runs without the Go toolchain. If a parent process has already used Trixer before forking, each child starts its own Go worker on its first Trixer call.

## Usage

```ruby
require "trixer"

Trixer::Combinator.combinations(adjacency_list: { patio: [:bar], bar: [] })
# => [[:patio, :bar]]
```

## Development

Run `bin/setup` to install dependencies and build the extension. Run `bundle exec rake spec` to rebuild as needed and run the Ruby tests, or use `bin/console` to try the Ruby API.

To install this gem onto your local machine, run `bundle exec rake install`. To release a new version, update the version number in `version.rb`, and then run `bundle exec rake release`, which will create a git tag for the version, push git commits and tags, and push the `.gem` file to [rubygems.org](https://rubygems.org).

## Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/larskuhnt/trixer. This project is intended to be a safe, welcoming space for collaboration, and contributors are expected to adhere to the [Contributor Covenant](http://contributor-covenant.org) code of conduct.

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).

## Code of Conduct

Everyone interacting in the Trixer project’s codebases, issue trackers, chat rooms and mailing lists is expected to follow the [code of conduct](https://github.com/larskuhnt/trixer/blob/master/CODE_OF_CONDUCT.md).
