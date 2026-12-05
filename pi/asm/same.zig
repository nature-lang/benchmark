const std = @import("std");

const V = @Vector(8, f64);

// the algorithm of pi.x: 8 contiguous chunks in the lanes of one 8 lane vector
pub fn main() !void {
    var threaded = std.Io.Threaded.init_single_threaded;
    const io = threaded.io();

    var file = try std.Io.Dir.cwd().openFile(io, "rounds.txt", .{});
    defer file.close(io);
    var buffer: [64]u8 = undefined;
    const n = try file.readPositionalAll(io, &buffer, 0);
    const rounds = try std.fmt.parseInt(i64, std.mem.trim(u8, buffer[0..n], " \r\n\t"), 10);

    const chunk = @divTrunc(rounds, 16) * 2;
    var sum: f64 = 1.0;
    if (chunk > 0) {
        const one: V = @splat(1.0);
        const two: V = @splat(2.0);
        var d: V = undefined;
        inline for (0..8) |j| {
            d[j] = @floatFromInt(2 * (2 + @as(i64, j) * chunk) - 1);
        }
        var a: V = @splat(0.0);
        const four = two + two;
        var e = d + two;
        var k = @divTrunc(chunk, 2);
        while (k > 0) : (k -= 1) {
            a = a - one / d;
            a = a + one / e;
            d = d + four;
            e = e + four;
        }
        var s: f64 = a[0];
        inline for (1..8) |j| {
            s += a[j];
        }
        sum += s;
    }

    var i: i64 = 2 + 8 * chunk;
    while (i <= rounds + 1) : (i += 1) {
        const x: f64 = if (@mod(i, 2) == 0) -1.0 else 1.0;
        sum += x / @as(f64, @floatFromInt(2 * i - 1));
    }

    var output_buf: [64]u8 = undefined;
    var writer = std.Io.File.stdout().writer(io, &output_buf);
    try writer.interface.print("{d:.16}\n", .{sum * 4.0});
    try writer.interface.flush();
}
