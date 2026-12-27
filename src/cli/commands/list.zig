const std = @import("std");
const types = @import("../types.zig");
const common = @import("common.zig");

pub fn parse(allocator: std.mem.Allocator, args: []const [:0]const u8) !types.ParseResult {
    const json_requested = common.argsContainFlag(args, "--json");
    if (args.len == 1 and common.isHelpFlag(std.mem.sliceTo(args[0], 0))) {
        return .{ .command = .{ .help = .list } };
    }

    var opts: types.ListOptions = .{};
    var direction: ?types.SortDirection = null;
    var i: usize = 0;
    while (i < args.len) : (i += 1) {
        const arg = std.mem.sliceTo(args[i], 0);
        const inline_sort = common.inlineFlagValue(arg, "--sort");
        if (std.mem.eql(u8, arg, "--sort") or inline_sort != null) {
            if (opts.sort != null) return common.usageErrorResultWithJson(allocator, .list, json_requested, "duplicate `--sort` for `list`.", .{});
            if (inline_sort == null) i += 1;
            const value = inline_sort orelse if (i < args.len) std.mem.sliceTo(args[i], 0) else "";
            const key: types.SortKey = if (std.mem.eql(u8, value, "5h"))
                .@"5h.quota"
            else if (std.mem.eql(u8, value, "weekly"))
                .@"weekly.quota"
            else
                std.meta.stringToEnum(types.SortKey, value) orelse
                    return common.usageErrorResultWithJson(allocator, .list, json_requested, "`--sort` requires a valid sort key. See `codex-auth list --help`.", .{});
            opts.sort = types.ListSort.init(key);
            continue;
        }
        if (std.mem.eql(u8, arg, "--asc") or std.mem.eql(u8, arg, "--desc")) {
            if (direction != null) return common.usageErrorResultWithJson(allocator, .list, json_requested, "specify only one of `--asc` and `--desc`.", .{});
            direction = if (std.mem.eql(u8, arg, "--asc")) .asc else .desc;
            continue;
        }
        if (std.mem.eql(u8, arg, "--live")) {
            if (opts.live) return common.usageErrorResultWithJson(allocator, .list, json_requested, "duplicate `--live` for `list`.", .{});
            opts.live = true;
            continue;
        }
        if (std.mem.eql(u8, arg, "--json")) {
            if (opts.json) return common.usageErrorResultWithJson(allocator, .list, true, "duplicate `--json` for `list`.", .{});
            opts.json = true;
            continue;
        }
        if (std.mem.eql(u8, arg, "--active")) {
            if (opts.active_only) return common.usageErrorResultWithJson(allocator, .list, json_requested, "duplicate `--active` for `list`.", .{});
            opts.active_only = true;
            continue;
        }
        if (std.mem.eql(u8, arg, "--api")) {
            switch (opts.api_mode) {
                .default => opts.api_mode = .force_api,
                .force_api => return common.usageErrorResultWithJson(allocator, .list, json_requested, "duplicate `--api` for `list`.", .{}),
                .skip_api => return common.usageErrorResultWithJson(allocator, .list, json_requested, "`--api` cannot be combined with `--skip-api` for `list`.", .{}),
            }
            continue;
        }
        if (std.mem.eql(u8, arg, "--skip-api")) {
            switch (opts.api_mode) {
                .default => opts.api_mode = .skip_api,
                .skip_api => return common.usageErrorResultWithJson(allocator, .list, json_requested, "duplicate `--skip-api` for `list`.", .{}),
                .force_api => return common.usageErrorResultWithJson(allocator, .list, json_requested, "`--skip-api` cannot be combined with `--api` for `list`.", .{}),
            }
            continue;
        }
        if (common.isHelpFlag(arg)) return common.usageErrorResultWithJson(allocator, .list, json_requested, "`--help` must be used by itself for `list`.", .{});
        if (arg.len > 1 and std.mem.startsWith(u8, arg, "-")) return common.usageErrorResultWithJson(allocator, .list, json_requested, "unknown flag `{s}` for `list`.", .{arg});
        return common.usageErrorResultWithJson(allocator, .list, json_requested, "unexpected argument `{s}` for `list`.", .{arg});
    }
    if (opts.live and opts.json) {
        return common.usageErrorResultWithJson(allocator, .list, true, "`--live` cannot be combined with `--json`.", .{});
    }
    if (opts.sort != null and opts.live) {
        return common.usageErrorResultWithJson(allocator, .list, json_requested, "`--sort` cannot be combined with `--live`.", .{});
    }
    if (opts.sort != null and opts.json) {
        return common.usageErrorResultWithJson(allocator, .list, true, "`--sort` cannot be combined with `--json`.", .{});
    }
    if (direction) |dir| {
        if (opts.sort) |*sort| {
            sort.direction = dir;
        } else return common.usageErrorResultWithJson(allocator, .list, json_requested, "`--asc` and `--desc` require `--sort`.", .{});
    }
    return .{ .command = .{ .list = opts } };
}
