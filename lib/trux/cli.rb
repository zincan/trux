# frozen_string_literal: true

module Trux
  class Cli < Thor
    BANNER = <<~'ART'
             _._                                        _._
      _.----|   |--------------------------------------|   |----._
   .-'      |.-.|                                      |.-.|      '-.
  '.       __| |__        _                            __| |__       .'
  |       |o_| |_o|     | |_ _ __ _   ___  __        |o_| |_o|       |
  |       ||_ @ _||     | __| '__| | | \ \/ /        ||_ @ _||       |
  |       |o_| |_o|     | |_| |  | |_| |>  <         |o_| |_o|       |
   '.        | |          \__|_|   \__,_/_/\_\           | |        .'
     '-._   |'-'|                                      |'-'|   _.-'
         '--|_ _|--------------------------------------|_ _|--'
              ~                                          ~
    ART

    def self.exit_on_failure?
      true
    end

    def self.help(shell, *)
      shell.say BANNER
      super
    end

    no_commands do
      def banner
        return if options[:json]

        say BANNER
      end
    end

    desc "start NAME", "Create worktree + tmux session from template or flags"
    option :branch, type: :string, desc: "Branch name"
    option :repo, type: :string, desc: "Repository path (enables AI mode)"
    option :worktree_dir, type: :string, desc: "Worktree directory"
    option :branch_convention, type: :string, desc: "Branch naming convention"
    option :windows, type: :string, desc: "Windows spec: 'name:cmd1,cmd2|name:cmd'"
    option :pre_window, type: :string, desc: "Command to run in each pane first"
    option :on_start, type: :string, desc: "Command to run after session creation"
    option :json, type: :boolean, default: false, desc: "Output JSON (AI mode)"
    option :no_attach, type: :boolean, default: false, desc: "Don't attach to tmux session"
    def start(name)
      banner
      opts = options.transform_keys(&:to_sym).merge(name: name)

      project = if opts[:repo] || opts[:windows]
                  Project.from_flags(opts)
                else
                  Project.load(name, opts)
                end

      project.resolve_branch
      project.create_worktree!(branch: project.branch)
      script = project.render

      Config.save_session(name, {
        "worktree_path" => project.worktree_path,
        "repo" => project.repo,
        "branch" => project.branch,
        "started_at" => Time.now.iso8601
      })

      if opts[:json]
        say project.to_json_status
        system("bash", "-c", script) unless opts[:no_attach]
      elsif opts[:no_attach]
        system("bash", "-c", script)
        say "Session '#{name}' started (detached)."
      else
        exec("bash", "-c", script)
      end
    end

    desc "new NAME", "Create a new template"
    def new(name)
      banner
      path = Config.create_template(name)
      editor = ENV["EDITOR"] || "vi"
      system(editor, path)
    end

    map "edit" => :new

    desc "list", "List available templates"
    option :json, type: :boolean, default: false, desc: "Output JSON"
    def list
      banner
      templates = Config.project_list
      if options[:json]
        say JSON.generate(templates)
      else
        if templates.empty?
          say "No templates found. Run `trux new <name>` to create one."
        else
          templates.each { |t| say t }
        end
      end
    end

    desc "delete NAME", "Delete a template"
    def delete(name)
      banner
      Config.validate!(name)
      path = Config.project(name)
      return unless yes?("Delete #{path}? (y/n)")

      File.delete(path)
      say "Deleted '#{name}'."
    end

    desc "sessions", "List active trux-managed tmux sessions"
    option :json, type: :boolean, default: false, desc: "Output JSON"
    def sessions
      banner
      active = Config.load_sessions
      if options[:json]
        say JSON.generate(active)
      else
        if active.empty?
          say "No active trux sessions."
        else
          active.each do |name, info|
            say "#{name}  branch:#{info['branch']}  worktree:#{info['worktree_path']}"
          end
        end
      end
    end

    desc "open NAME", "Attach to an existing tmux session"
    def open(name)
      banner
      sessions = Config.load_sessions
      unless sessions.key?(name)
        raise Thor::Error, "No active session '#{name}'. Run `trux sessions` to see active sessions."
      end

      exec("tmux", "attach-session", "-t", name)
    end

    desc "doctor", "Check system dependencies"
    option :json, type: :boolean, default: false, desc: "Output JSON"
    def doctor
      banner
      results = Doctor.check_all
      if options[:json]
        say JSON.generate(results)
      else
        results.each do |name, check|
          status = check[:ok] ? "\u2714" : "\u2718"
          say "#{status} #{name}: #{check[:detail]}"
        end
      end
    end

    desc "version", "Display version"
    def version
      banner
      say "trux #{Trux::VERSION}"
    end

    map "-v" => :version
    map "--version" => :version
  end
end
