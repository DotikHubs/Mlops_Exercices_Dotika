"""Time a 4096x4096 matmul on CPU, then on GPU if available."""
# The bench measures one thing: how long the SAME computation takes on the
# CPU versus on the GPU, so the comparison is fair - same operation, same
# size, only the device changes.
import time

import torch

SIZE = 4096
ROUNDS = 10


def bench(device):
    a = torch.randn(SIZE, SIZE, device=device)
    b = torch.randn(SIZE, SIZE, device=device)
    torch.matmul(a, b)  # warmup
    if device == "cuda":
        # CUDA calls are asynchronous: torch.matmul returns to Python as soon
        # as the work is queued on the GPU, not once it has actually run.
        # synchronize() blocks until the queue is empty, so the clock below
        # starts and stops on a GPU that is genuinely idle rather than one
        # still catching up - without it you would be timing how fast Python
        # can queue instructions, not how fast the GPU computes.
        torch.cuda.synchronize()
    start = time.perf_counter()
    for _ in range(ROUNDS):
        torch.matmul(a, b)
    if device == "cuda":
        torch.cuda.synchronize()
    return (time.perf_counter() - start) / ROUNDS


cpu_time = bench("cpu")
print(f"cpu:  {cpu_time * 1000:.1f} ms per matmul")

if torch.cuda.is_available():
    gpu_time = bench("cuda")
    print(f"cuda: {gpu_time * 1000:.1f} ms per matmul")
    print(f"speedup: x{cpu_time / gpu_time:.1f}")
else:
    print("cuda not available in this container")
