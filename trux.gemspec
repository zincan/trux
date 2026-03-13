# frozen_string_literal: true

require_relative "lib/trux/version"

Gem::Specification.new do |spec|
  spec.name = "trux"
  spec.version = Trux::VERSION
  spec.authors = ["Nathan Andrew"]
  spec.summary = "Git worktrees + tmux sessions"
  spec.description = "A CLI that combines git worktrees with tmux sessions, inspired by tmuxinator."
  spec.homepage = "https://github.com/zincan/trux"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.1.0"

  spec.files = Dir["lib/**/*", "bin/*", "LICENSE", "README.md"]
  spec.bindir = "bin"
  spec.executables = ["trux"]

  spec.add_dependency "thor", "~> 1.3"
  spec.add_dependency "erubi", "~> 1.12"

  spec.post_install_message = "Run `trux doctor` to verify your setup."
end
