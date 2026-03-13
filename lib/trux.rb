# frozen_string_literal: true

require "erubi"
require "fileutils"
require "json"
require "open3"
require "shellwords"
require "thor"
require "yaml"

require_relative "trux/version"
require_relative "trux/config"
require_relative "trux/doctor"
require_relative "trux/worktree"
require_relative "trux/pane"
require_relative "trux/window"
require_relative "trux/project"
require_relative "trux/cli"

module Trux
end
