# Asynchronous FIFO Design using Verilog HDL

![HDL](https://img.shields.io/badge/HDL-Verilog-blue)
![Design](https://img.shields.io/badge/Design-RTL-green)
![Domain](https://img.shields.io/badge/Domain-VLSI%20%7C%20Digital%20Design-orange)
![CDC](https://img.shields.io/badge/CDC-Asynchronous%20FIFO-purple)

## Overview

This project implements a parameterized Asynchronous First-In First-Out (FIFO) buffer using Verilog HDL. It enables ordered data transfer between two independent clock domains operating at different frequencies or phases.

The design uses binary read/write pointers for memory addressing, Gray-coded pointers for Clock Domain Crossing (CDC), and two-stage flip-flop synchronizers to reduce the risk of metastability. Dedicated full and empty detection logic prevents FIFO overflow and underflow during enabled operations.

## Key Features

- Independent read and write clock domains
- Parameterized data width and FIFO depth
- Default configuration: 32-bit data width and 16 memory locations
- Binary-to-Gray code conversion
- Two-stage pointer synchronization across clock domains
- Registered FIFO full and empty flags
- Overflow and underflow prevention
- Active-low asynchronous resets
- Modular RTL architecture
- Asynchronous (combinational) memory read and synchronous memory write

## Block Diagram

![Asynchronous FIFO Architecture](docs/async_fifo_architecture.webp)

*Architecture reference: [VLSI Verify](https://vlsiverify.com/). The illustration shows an example with eight memory locations; the implemented FIFO defaults to 16.*

## Design Specifications

| Parameter | Description | Default value |
| --- | --- | --- |
| WIDTH | Data bus width | 32 bits |
| DEPTH | Number of FIFO entries | 16 |
| ADDER | Address width (`$clog2(DEPTH)`) | 4 bits |
| Pointer width | Address width + wraparound bit | 5 bits |
| Storage capacity | WIDTH × DEPTH | 512 bits |
| Write clock | Independent write clock | `we_clk` |
| Read clock | Independent read clock | `re_clk` |
| Reset | Active-low asynchronous | `we_rst`, `re_rst` |

## RTL Architecture

The design consists of four Verilog modules, with two instances of the synchronizer module.

| Module | Function |
| --- | --- |
| `Async_fifo` | Top-level integration, FIFO memory and data transfer |
| `async_fifo_write` | Write pointer generation and full flag detection |
| `async_fifo_read` | Read pointer generation and empty flag detection |
| `fifo_synchronizer` | Two-stage synchronization of Gray-coded pointers |

### 1. FIFO Memory

The FIFO uses a parameterized memory array. Data is written on the rising edge of the write clock when `we_en` is asserted and the FIFO is not full.

```verilog
reg [WIDTH-1:0] mem [0:DEPTH-1];

always @(posedge we_clk) begin
    if (we_en && !full)
        mem[we_addr] <= W_data;
end

assign r_data = mem[re_addr];
```

The read data is continuously available at the current read address. A valid read transaction occurs on the rising edge of `re_clk` when `re_en && !empty` is true.

### 2. Write Pointer Handler

- Maintains the binary and Gray-coded write pointers.
- Increments the write pointer only when a valid write occurs.
- Uses the lower address bits to access FIFO memory.
- Compares the next Gray-coded write pointer against the synchronized read pointer to generate the full flag.

### 3. Read Pointer Handler

- Maintains the binary and Gray-coded read pointers.
- Increments the read pointer only when a valid read occurs.
- Uses the lower address bits to select the current FIFO entry.
- Compares the next Gray-coded read pointer against the synchronized write pointer to generate the empty flag.

### 4. Clock Domain Crossing and Synchronization

The binary pointers are converted into Gray code before crossing clock domains. Consecutive Gray-coded pointer values differ by one bit, reducing the risk of inconsistent multi-bit sampling.

```verilog
assign we_grey_next = (we_bin_next >> 1) ^ we_bin_next;
assign re_grey_next = (re_bin_next >> 1) ^ re_bin_next;
```

Two-stage synchronizers transfer the read pointer into the write clock domain and the write pointer into the read clock domain.

```verilog
always @(posedge clk or negedge rst) begin
    if (!rst) begin
        dout_stage1 <= {WIDTH{1'b0}};
        dout <= {WIDTH{1'b0}};
    end else begin
        dout_stage1 <= din;
        dout <= dout_stage1;
    end
end
```

This reduces the probability of metastability propagating into the destination logic; it does not eliminate metastability entirely.

## Full and Empty Detection

### FIFO Full

The FIFO becomes full when the next write pointer equals the synchronized read pointer with its two most significant Gray-code bits inverted.

```verilog
assign full_next = (we_grey_next ==
    {~re_grey_sync[ADDER:ADDER-1], re_grey_sync[ADDER-2:0]});
```

### FIFO Empty

The FIFO becomes empty when the next read pointer equals the synchronized write pointer.

```verilog
assign empty_next = (re_grey_next == we_grey_sync);
```

Both flags are registered in their respective clock domains. Pointer synchronization introduces latency, so flag deassertion can be delayed after activity in the opposite clock domain.

## Top-Level Interface

| Signal | Direction | Width | Description |
| --- | --- | --- | --- |
| `we_clk` | Input | 1 | Write clock |
| `we_en` | Input | 1 | Write enable |
| `we_rst` | Input | 1 | Active-low write reset |
| `W_data` | Input | WIDTH | Input data |
| `full` | Output | 1 | FIFO full flag |
| `re_clk` | Input | 1 | Read clock |
| `re_en` | Input | 1 | Read enable |
| `re_rst` | Input | 1 | Active-low read reset |
| `r_data` | Output | WIDTH | Data at current read address |
| `empty` | Output | 1 | FIFO empty flag |

## Working Principle

1. Reset both clock domains to initialize pointers and flags. Initially, `full = 0` and `empty = 1`.
2. Write data into memory when write enable is asserted and the FIFO is not full.
3. Increment the binary write pointer and update its Gray-coded representation.
4. Synchronize the Gray-coded write pointer into the read clock domain.
5. Read data when read enable is asserted and the FIFO is not empty.
6. Increment the read pointer and synchronize its Gray-coded representation into the write clock domain.
7. Update the full and empty flags to control further transactions.

## Repository Structure

Suggested layout:

```text
Asynchronous-FIFO/
├── rtl/
│   └── Async_fifo.v
├── docs/
│   └── async_fifo_architecture.webp
└── README.md
```

All four RTL modules may be stored in the same `Async_fifo.v` source file.

## Simulation and Verification

The design includes a simulation-only `$display` statement that logs the read pointer and data for valid read transactions. A separate testbench should drive independent read and write clocks and check the following scenarios:

| Test scenario | Expected behavior |
| --- | --- |
| Reset | FIFO empty, not full, pointers initialized to zero |
| Single write and read | Written data is retrieved correctly |
| Sequential writes and reads | FIFO ordering is maintained |
| FIFO full condition | Additional writes are blocked |
| FIFO empty condition | Additional read-pointer increments are blocked |
| Different clock frequencies | Ordered transfer across both clock domains |
| Concurrent read and write | Valid transactions proceed independently |
| Pointer wraparound | Circular memory addressing operates correctly |
| Randomized traffic | Accepted read data matches a reference queue |

These are proposed verification scenarios, not reported simulation results. A testbench and waveforms can be added to the repository after verification.

## Design Considerations

- `DEPTH` must be a power of two and at least 4 for the current pointer comparison implementation.
- `r_data` should only be treated as valid when the FIFO is not empty. Memory contents are not reset.
- Both clock domains should be reset in a coordinated manner. Independent reset during active data transfer is not supported by the current design.
- Reset deassertion should be synchronized to each local clock for robust hardware implementation.
- Physical implementation requires appropriate CDC timing constraints for Gray-coded pointer crossings.
- The `$display` statement is intended for simulation and can be guarded or removed for synthesis.

## Applications

- Clock Domain Crossing in SoC and FPGA designs
- Multi-clock digital systems
- Communication interfaces and data buffering
- Producer-consumer hardware architectures
- Data transfer between independently clocked processing modules

## Skills Demonstrated

Verilog HDL, RTL Design, Digital Logic Design, Asynchronous FIFO, Clock Domain Crossing (CDC), Metastability Mitigation, Gray Code, Binary Counters, Pointer Synchronization, Memory Design, Parameterized RTL and Full/Empty Flag Generation.

## Future Enhancements

- Develop a self-checking SystemVerilog testbench with a scoreboard.
- Add SystemVerilog assertions for overflow, underflow and pointer behavior.
- Implement almost-full and almost-empty flags.
- Add synchronized reset deassertion.
- Perform synthesis, static timing analysis and CDC verification.
- Include simulation waveforms and synthesis reports.

## References

- [VLSI Verify](https://vlsiverify.com/) — asynchronous FIFO architecture illustration.
- Clifford E. Cummings, *Simulation and Synthesis Techniques for Asynchronous FIFO Design*, SNUG 2002.
