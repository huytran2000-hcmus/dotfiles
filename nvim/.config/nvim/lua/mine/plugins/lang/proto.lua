return {
    {
        "nvim-treesitter/nvim-treesitter",
        opts = { ensure_installed = { "proto" } },
    },
    {
        "neovim/nvim-lspconfig",
        opts = {
            servers = {
                buf_ls = {
                    -- nvim-lspconfig returns true for every client. Neovim 0.12
                    -- calls that on all clients, so null-ls is "reused" and buf never starts.
                    reuse_client = function(client, config)
                        return client.name == config.name and not client:is_stopped()
                    end,
                },
            },
        },
    },
}
