local opts = function()
    local actions = require("telescope.actions")
    local open_with_trouble = function(...)
        return require("trouble.sources.telescope").open(...)
    end
    return {
        defaults = {
            prompt_prefix = " ",
            selection_caret = " ",
            sorting_strategy = "ascending",
            layout_config = {
                prompt_position = "top",
            },
            path_display = {
                "truncate",
                shorten = { len = 1, exclude = { 1, -2, -1 } },
            },
            cache_picker = {
                num_pickers = 5,
            },
            preview = {
                filesize_limit = 1,
            },
            mappings = {
                i = {
                    ["<Cr>"] = actions.select_default,
                    ["<C-c>"] = actions.close,
                    ["<C-/>"] = actions.which_key,
                    ["<C-j>"] = actions.move_selection_next,
                    ["<C-k>"] = actions.move_selection_previous,
                    -- ["<C-h>"] = actions.moveper
                    ["<C-n>"] = actions.cycle_history_next,
                    ["<C-p>"] = actions.cycle_history_prev,
                    ["<C-d>"] = actions.preview_scrolling_down,
                    ["<C-u>"] = actions.preview_scrolling_up,
                    ["<Tab>"] = actions.toggle_selection + actions.move_selection_next,
                    ["<S-Tab>"] = actions.toggle_selection + actions.move_selection_previous,
                    ["<C-q>"] = actions.send_to_qflist + actions.open_qflist,
                    ["<M-q>"] = actions.send_selected_to_qflist + actions.open_qflist,
                    ["<M-t>"] = open_with_trouble,
                    ["<C-x>"] = actions.select_horizontal,
                    ["<C-v>"] = actions.select_vertical,
                    ["<C-t>"] = actions.select_tab,
                    ["<C-l>"] = actions.complete_tag,
                },
                n = {
                    ["<Cr>"] = actions.select_default,
                    ["<Esc>"] = actions.close,
                    ["<?>"] = actions.which_key,
                    ["<C-d>"] = actions.preview_scrolling_down,
                    ["<C-u>"] = actions.preview_scrolling_up,
                    ["H"] = actions.move_to_top,
                    ["M"] = actions.move_to_middle,
                    ["L"] = actions.move_to_bottom,
                    ["gg"] = actions.move_to_top,
                    ["G"] = actions.move_to_bottom,
                    ["<Tab>"] = actions.toggle_selection + actions.move_selection_next,
                    ["<S-Tab>"] = actions.toggle_selection + actions.move_selection_previous,
                    ["<C-q>"] = actions.send_to_qflist + actions.open_qflist,
                    ["<M-q>"] = actions.send_selected_to_qflist + actions.open_qflist,
                    ["<M-t>"] = open_with_trouble,
                    ["<C-x>"] = actions.select_horizontal,
                    ["<C-v>"] = actions.select_vertical,
                    ["<C-t>"] = actions.select_tab,
                }
            }
        },
        pickers = {
            find_files = {
                find_command = { "fd", "-t", "f", "-H", "-E", ".git" },
            },
            live_grep = {
            },
            buffers = {
                sort_lastused = true,
                sort_mru = true,
            },
            colorscheme = {
                theme = "cursor",
                enable_preview = true,
            },
        },
    }
end

-- Like builtin.lsp_document_symbols, but the selection starts on the innermost symbol enclosing the cursor.
-- The list itself stays in file order.
local document_symbols = function(kinds)
    local bufnr = vim.api.nvim_get_current_buf()
    local winnr = vim.api.nvim_get_current_win()
    local cursor = vim.api.nvim_win_get_cursor(winnr)
    local client = vim.lsp.get_clients({ bufnr = bufnr, method = "textDocument/documentSymbol" })[1]
    if not client then
        vim.notify("No LSP client supports textDocument/documentSymbol", vim.log.levels.INFO)
        return
    end

    local wanted = {}
    for _, kind in ipairs(kinds) do
        wanted[kind] = true
    end

    local params = { textDocument = vim.lsp.util.make_text_document_params(bufnr) }
    client:request("textDocument/documentSymbol", params, function(err, result)
        if err then
            vim.notify(err.message, vim.log.levels.ERROR)
            return
        end

        -- Drop method declarations inside interfaces so only the implementations are listed.
        local SymbolKind = vim.lsp.protocol.SymbolKind
        local interfaces = {}
        for _, symbol in ipairs(result or {}) do
            if symbol.kind == SymbolKind.Interface then
                interfaces[symbol.name] = true
            end
        end
        local function prune(symbols, in_interface)
            local kept = {}
            for _, symbol in ipairs(symbols) do
                local is_method = symbol.kind == SymbolKind.Method or symbol.kind == SymbolKind.Function
                local declared_in_interface = in_interface
                    or (symbol.location and symbol.containerName and interfaces[symbol.containerName])
                if not (is_method and declared_in_interface) then
                    if symbol.children then
                        symbol.children = prune(symbol.children, symbol.kind == SymbolKind.Interface)
                    end
                    table.insert(kept, symbol)
                end
            end
            return kept
        end
        result = prune(result or {}, false)

        local items = vim.tbl_filter(function(item)
            return wanted[item.kind:lower()]
        end, vim.lsp.util.symbols_to_items(result or {}, bufnr, client.offset_encoding))
        if vim.tbl_isempty(items) then
            vim.notify("No document symbols found", vim.log.levels.INFO)
            return
        end

        table.sort(items, function(a, b)
            if a.lnum ~= b.lnum then
                return a.lnum < b.lnum
            end
            return a.col < b.col
        end)

        -- symbols_to_items keeps only the name range (selectionRange) of a DocumentSymbol,
        -- so find the innermost symbol enclosing the cursor from the full range in the raw result.
        local row, col = cursor[1] - 1, cursor[2]
        local contains = function(range)
            local s, e = range.start, range["end"]
            local after_start = row > s.line or (row == s.line and col >= s.character)
            local before_end = row < e.line or (row == e.line and col <= e.character)
            return after_start and before_end
        end
        local enclosing
        local function walk(symbols)
            for _, symbol in ipairs(symbols) do
                local range = symbol.range or (symbol.location and symbol.location.range)
                if range and contains(range) then
                    local kind = vim.lsp.protocol.SymbolKind[symbol.kind] or "Unknown"
                    if wanted[kind:lower()] then
                        enclosing = { symbol = symbol, kind = kind }
                    end
                    walk(symbol.children or {})
                end
            end
        end
        walk(result or {})

        local current
        if enclosing then
            local range = enclosing.symbol.selectionRange or enclosing.symbol.location.range
            local prefix = string.format("[%s] %s", enclosing.kind, enclosing.symbol.name)
            for i, item in ipairs(items) do
                if item.lnum == range.start.line + 1 and vim.startswith(item.text, prefix) then
                    current = i
                    break
                end
            end
        end
        for _, item in ipairs(items) do
            item.bufnr = bufnr
        end

        local conf = require("telescope.config").values
        local picker_opts = { bufnr = bufnr, winnr = winnr, path_display = { "hidden" } }
        require("telescope.pickers").new(picker_opts, {
            prompt_title = "LSP Document Symbols",
            finder = require("telescope.finders").new_table({
                results = items,
                entry_maker = require("telescope.make_entry").gen_from_lsp_symbols(picker_opts),
            }),
            previewer = conf.qflist_previewer(picker_opts),
            sorter = conf.prefilter_sorter({
                tag = "symbol_type",
                sorter = conf.generic_sorter(picker_opts),
            }),
            -- Keep file order. "closest" only uses this index while the prompt is empty;
            -- typing selects the best match instead of whatever now sits at this index.
            default_selection_index = current,
            selection_strategy = "closest",
            -- The result completor selects this index, then forces the results cursor to
            -- line 1. set_selection no-ops when that row is already selected, so scroll
            -- explicitly or a symbol below the fold stays off screen.
            on_complete = {
                function(picker)
                    if not current or picker:_get_prompt() ~= "" then
                        return
                    end
                    local row = picker:get_row(current)
                    picker:set_selection(row)
                    if vim.api.nvim_win_is_valid(picker.results_win) then
                        vim.api.nvim_win_set_cursor(picker.results_win, { row + 1, 0 })
                    end
                end,
            },
            push_cursor_on_edit = true,
            push_tagstack_on_edit = true,
        }):find()
    end, bufnr)
end

return {
    {
        -- https://github.com/nvim-telescope/telescope.nvim
        "nvim-telescope/telescope.nvim",
        branch = "master",
        cmd = "Telescope",
        init = function()
            vim.cmd.cabbrev("tl", "Telescope")
        end,
        dependencies = {
            { "nvim-lua/plenary.nvim" },
            {
                "nvim-telescope/telescope-fzf-native.nvim",
                build = "make",
            },
            -- { 'nvim-telescope/telescope-ui-select.nvim' },
            {
                "nvim-tree/nvim-web-devicons",
                event = { "UIEnter" }
            }
        },
        opts = opts,
        config = function(_, opts)
            require("telescope").setup(opts)
            require('telescope').load_extension('fzf')
            require("telescope").load_extension("miniharp")
            require("telescope").load_extension("worktree")
            -- require('telescope').load_extension('ui-select')
        end,
        keys = {
            {
                "<leader>ff",
                function()
                    require("telescope.builtin").find_files()
                end,
                desc = "Fuzzy find files"
            },
            {
                "<leader>fF",
                function()
                    require("telescope.builtin").find_files({
                        prompt_title = "Find All Files",
                        find_command = { "fd", "-HI", "-E", ".git", "-E", "node_modules" },
                    })
                end,
                desc = "Fuzzy find all files (including ignored)"
            },
            {
                "<leader>ft",
                function()
                    require("telescope.builtin").find_files({
                        prompt_title = "Find Files (no tests)",
                        find_command = {
                            "fd", "-t", "f", "-H", "-E", ".git",
                            "-E", "*_test.go",
                            "-E", "*Test.java",
                            "-E", "**/src/test/**",
                        },
                    })
                end,
                desc = "Fuzzy find files (exclude tests)"
            },
            {
                "<leader>f%",
                function() require("telescope.builtin").current_buffer_fuzzy_find() end,
                desc = "Fuzzy find current buffer"
            },
            {
                "<leader>fs",
                function()
                    document_symbols({
                        "class", "constructor", "enum", "function", "interface", "module", "method",
                        "property", "struct", "variable", "constant", "object",
                    })
                end,
                desc = "Fuzzy find buffer symbols"
            },
            {
                "<leader>fe",
                function() require("telescope.builtin").live_grep() end,
                desc = "Fuzzy live grep"
            },
            {
                "<leader>fb",
                function() require("telescope.builtin").buffers() end,
                desc = "Fuzzy find in buffers"
            },
            {
                "<leader>fh",
                function() require("telescope.builtin").help_tags() end,
                desc = "Fuzzy find help tags"
            },
            {
                "<leader>f*",
                function() require("telescope.builtin").grep_string() end,
                desc = "Fuzzy find the string under cursor"
            },
            {
                "<leader>fd",
                function() require("telescope.builtin").diagnostics() end,
                desc = "Fuzzy find diagnostics"
            },
            {
                "<leader>fo",
                function() require("telescope.builtin").oldfiles() end,
                desc = "Fuzzy find old files"
            },
            {
                "<leader>fr",
                function() require("telescope.builtin").resume() end,
                desc = "Resume last telescope picker"
            },
            {
                "<leader>fgb",
                function() require("telescope.builtin").git_branches(require('telescope.themes').get_dropdown()) end,
                desc = "Fuzzy checkout git branch"
            },
            {
                "<leader>fgt",
                function() require("telescope.builtin").git_status() end,
                desc = "Fuzzy check git file status"
            },
            {
                "<leader>fgc",
                function() require("telescope.builtin").git_commits() end,
                desc = "Fuzzy checkout and reset git commits"
            },
            {
                "<leader>fgh",
                function() require("telescope.builtin").git_bcommits() end,
                desc = "Fuzzy find git commits of current buffer"
            },
            {
                "<leader>fgw",
                function() require("telescope").extensions.worktree.worktrees() end,
                desc = "Switch git worktree"
            },
            {
                "<leader>fgW",
                function() require("telescope").extensions.worktree.create() end,
                desc = "Create git worktree"
            }
        },

    },
}
