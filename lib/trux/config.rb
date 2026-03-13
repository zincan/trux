# frozen_string_literal: true

module Trux
  module Config
    extend self

    def directory
      dir = ENV["TRUX_CONFIG_DIR"] ||
            (ENV["XDG_CONFIG_HOME"] ? File.join(ENV["XDG_CONFIG_HOME"], "trux") : nil) ||
            File.expand_path("~/.config/trux")
      FileUtils.mkdir_p(dir)
      dir
    end

    def project(name)
      %w[yml yaml].each do |ext|
        path = File.join(directory, "#{name}.#{ext}")
        return path if File.exist?(path)
      end
      nil
    end

    def exists?(name)
      !project(name).nil?
    end

    def project_list
      Dir.glob(File.join(directory, "**/*.{yml,yaml}"))
         .map { |f| File.basename(f, File.extname(f)) }
         .reject { |n| n.start_with?(".") }
         .sort
    end

    def validate!(name)
      raise Thor::Error, "Template '#{name}' not found. Run `trux list` to see available templates." unless exists?(name)
    end

    def create_template(name)
      dest = File.join(directory, "#{name}.yml")
      raise Thor::Error, "Template '#{name}' already exists at #{dest}" if File.exist?(dest)

      sample_content = File.read(sample_path)
      rendered = eval(Erubi::Engine.new(sample_content).src, binding, sample_path) # rubocop:disable Security/Eval
      File.write(dest, rendered)
      dest
    end

    def sample_path
      File.expand_path("assets/sample.yml", __dir__)
    end

    # Session tracking

    def sessions_file
      File.join(directory, ".sessions.json")
    end

    def load_sessions
      return {} unless File.exist?(sessions_file)

      data = JSON.parse(File.read(sessions_file))
      prune_sessions(data)
    rescue JSON::ParserError
      {}
    end

    def save_session(name, info)
      sessions = load_sessions
      sessions[name] = info
      File.write(sessions_file, JSON.pretty_generate(sessions))
    end

    def remove_session(name)
      sessions = load_sessions
      sessions.delete(name)
      File.write(sessions_file, JSON.pretty_generate(sessions))
    end

    private

    def prune_sessions(sessions)
      live = tmux_sessions
      pruned = sessions.select { |name, _| live.include?(name) }
      File.write(sessions_file, JSON.pretty_generate(pruned)) if pruned.size != sessions.size
      pruned
    end

    def tmux_sessions
      out, _, status = Open3.capture3("tmux", "list-sessions", "-F", "#{'{'}#S#{'}'}") # #S = session name
      return [] unless status.success?

      out.strip.split("\n")
    end
  end
end
