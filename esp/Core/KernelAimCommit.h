#pragma once
#include <cmath>
#include <cstdint>

namespace KernelAimCommit {
struct Rotation { float x, y, z, w; };
enum class Result { Rejected, Unreadable, WriteFailed, Changed, Verified };
inline bool Valid(const Rotation &q) {
    const float n=q.x*q.x+q.y*q.y+q.z*q.z+q.w*q.w;
    return std::isfinite(n) && n>.98f && n<1.02f;
}
template<class Guard, class Read, class Write>
Result Commit(uint64_t address, const Rotation &desired, Guard guard, Read read, Write write) {
    if (!Valid(desired) || !guard()) return Result::Rejected;
    Rotation before{};
    if (!read(address,before) || !Valid(before)) return Result::Unreadable;
    // Revalidate after the read. A shot, weapon or match can change while a
    // kernel read is pending. Do not retry a failed or externally changed write.
    if (!guard()) return Result::Rejected;
    if (!write(address,desired)) return Result::WriteFailed;
    Rotation after{};
    if (!read(address,after) || !Valid(after)) return Result::Changed;
    float dot=after.x*desired.x+after.y*desired.y+after.z*desired.z+after.w*desired.w;
    return std::fabs(dot)>.9999f ? Result::Verified : Result::Changed;
}
}
