# Asynchronous FIFO Design Using Verilog HDL

## 1. Project Overview

This project implements a parameterized Asynchronous First-In First-Out (FIFO) memory using Verilog HDL. The design enables reliable data transfer between two independent clock domains operating at different clock frequencies.

The asynchronous FIFO utilizes binary pointers for memory addressing, Gray code pointers for Clock Domain Crossing (CDC), and two-stage flip-flop synchronizers to reduce the risk of metastability.

The design incorporates independent read and write pointer handlers, along with full and empty detection logic to prevent FIFO overflow and underflow.

## 2. Key Features

- Parameterized RTL design using Verilog HDL.
- Default data width of 32 bits.
- Default FIFO depth of 16 locations.
- Independent read and write clock domains.
- Binary and Gray code pointer generation.
- Clock Domain Crossing (CDC).
- Two-stage flip-flop synchronization.
- Metastability risk reduction.
- Automatic full and empty flag generation.
- FIFO overflow and underflow prevention.
- Active-low asynchronous reset.
- Modular and reusable RTL architecture.
- Pointer wrap-around mechanism.

## 3. Architecture Block Diagram

![Asynchronous FIFO Architecture](docs/async_fifo_architecture.webp)

*Architecture diagram reference: VLSI Verify.*

## 4. Design Specifications

| Parameter | Specification |
|---|---|
| HDL | Verilog HDL |
| FIFO Type | Asynchronous FIFO |
| Data Width | 32 bits |
| FIFO Depth | 16 locations |
| Memory Capacity | 512 bits |
| Address Width | 4 bits |
| Pointer Width | 5 bits |
| Clock Domains | Independent Read and Write |
| Synchronization | Two-Stage Flip-Flop Synchronizer |
| Pointer Encoding | Binary and Gray Code |
| Reset Type | Active-Low Asynchronous Reset |
| Read Operation | Asynchronous Memory Read |
| Write Operation | Synchronous Memory Write |

## 5. RTL Design Architecture

The asynchronous FIFO consists of four major modules:

| Module | Description |
|---|---|
| Async_fifo | Top-level FIFO module |
| async_fifo_write | Write pointer and full flag generation |
| async_fifo_read | Read pointer and empty flag generation |
| fifo_synchronizer | Two-stage pointer synchronization |

### 5.1 Top-Level FIFO Module

The top-level module integrates the FIFO memory, read pointer handler, write pointer handler, and two synchronizer instances.

The FIFO memory is implemented using a parameterized register array.

```verilog
reg [WIDTH-1:0] mem [0:DEPTH-1];
```

Data is written into the FIFO when the write enable signal is asserted and the FIFO is not full.

```verilog
always @(posedge we_clk) begin
    if (we_en && !full) begin
        mem[we_addr] <= W_data;
    end
end
```

The read data is continuously available at the current read address.

```verilog
assign r_data = mem[re_addr];
```

### 5.2 Write Pointer Handler

The write pointer handler operates in the write clock domain.

Its primary functions are:

- Generate the binary write pointer.
- Generate the Gray-coded write pointer.
- Provide the memory write address.
- Compare the write pointer with the synchronized read pointer.
- Generate the FIFO full flag.
- Prevent pointer advancement when the FIFO is full.

```verilog
assign we_bin_next = we_bin + (we_en & ~full);
```

### 5.3 Read Pointer Handler

The read pointer handler operates in the read clock domain.

Its primary functions are:

- Generate the binary read pointer.
- Generate the Gray-coded read pointer.
- Provide the memory read address.
- Compare the read pointer with the synchronized write pointer.
- Generate the FIFO empty flag.
- Prevent pointer advancement when the FIFO is empty.

```verilog
assign re_bin_next = re_bin + (re_en & ~empty);
```

## 6. Clock Domain Crossing (CDC)

Asynchronous FIFO is commonly used to transfer data between two clock domains without requiring a fixed phase or frequency relationship between their clocks.

Directly transferring binary pointers between asynchronous clock domains may result in incorrect pointer sampling because multiple binary bits can change simultaneously.

To overcome this problem, the design uses:

- Gray code pointer encoding.
- Two-stage flip-flop synchronizers.
- Independent read and write pointer logic.
- Full and empty flag generation within their respective clock domains.

The write pointer is synchronized into the read clock domain, while the read pointer is synchronized into the write clock domain.

## 7. Binary to Gray Code Conversion

Gray code is used because only one bit changes between consecutive pointer values, reducing the risk of inconsistent pointer sampling during Clock Domain Crossing.

The binary-to-Gray code conversion formula is:

Gray Code = Binary XOR (Binary >> 1)

Verilog implementation:

```verilog
assign we_grey_next = (we_bin_next >> 1) ^ we_bin_next;

assign re_grey_next = (re_bin_next >> 1) ^ re_bin_next;
```

### Binary and Gray Code Sequence

| Decimal | Binary | Gray Code |
|---|---|---|
| 0 | 0000 | 0000 |
| 1 | 0001 | 0001 |
| 2 | 0010 | 0011 |
| 3 | 0011 | 0010 |
| 4 | 0100 | 0110 |
| 5 | 0101 | 0111 |
| 6 | 0110 | 0101 |
| 7 | 0111 | 0100 |

## 8. Two-Stage Flip-Flop Synchronizer

A two-stage flip-flop synchronizer is used to transfer Gray-coded pointers between the asynchronous clock domains.

The first flip-flop samples the incoming pointer, while the second flip-flop provides additional settling time, reducing the probability of metastability propagating into the destination logic.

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

Two synchronizer instances are used:

- Read pointer synchronization into the write clock domain.
- Write pointer synchronization into the read clock domain.

## 9. FIFO Full and Empty Detection

### 9.1 Empty Condition

The FIFO becomes empty when the next Gray-coded read pointer equals the synchronized Gray-coded write pointer.

```verilog
assign empty_next = (re_grey_next == we_grey_sync);
```

When the FIFO is empty:

- The empty flag is asserted.
- The read pointer stops incrementing.
- Further valid read transactions are prevented.

### 9.2 Full Condition

The FIFO becomes full when the next Gray-coded write pointer matches the synchronized Gray-coded read pointer with its two most significant bits inverted.

```verilog
assign full_next = (
    we_grey_next == {
        ~re_grey_sync[ADDER:ADDER-1],
        re_grey_sync[ADDER-2:0]
    }
);
```

When the FIFO is full:

- The full flag is asserted.
- The write pointer stops incrementing.
- Further write transactions are prevented.

### 9.3 Extra Pointer Bit

An additional pointer bit is used to distinguish between full and empty conditions during pointer wrap-around.

For a FIFO depth of 16:

- Memory address width = 4 bits.
- Binary pointer width = 5 bits.
- Gray code pointer width = 5 bits.

## 10. Input and Output Port Description

| Signal | Direction | Width | Description |
|---|---|---|---|
| we_clk | Input | 1 bit | Write clock |
| we_en | Input | 1 bit | Write enable |
| we_rst | Input | 1 bit | Active-low write reset |
| W_data | Input | WIDTH | Write data |
| full | Output | 1 bit | FIFO full flag |
| re_clk | Input | 1 bit | Read clock |
| re_en | Input | 1 bit | Read enable |
| re_rst | Input | 1 bit | Active-low read reset |
| r_data | Output | WIDTH | Read data |
| empty | Output | 1 bit | FIFO empty flag |

## 11. Working Principle

### Write Operation

1. The write enable signal is asserted.
2. The FIFO checks the full flag.
3. If the FIFO is not full, input data is stored at the current write address.
4. The binary write pointer is incremented.
5. The updated binary pointer is converted into Gray code.
6. The Gray-coded write pointer is synchronized into the read clock domain.
7. The full flag is updated.

### Read Operation

1. The read enable signal is asserted.
2. The FIFO checks the empty flag.
3. If the FIFO is not empty, data at the current read address is consumed.
4. The binary read pointer is incremented.
5. The updated binary pointer is converted into Gray code.
6. The Gray-coded read pointer is synchronized into the write clock domain.
7. The empty flag is updated.

### Reset Operation

During reset:

- Binary read and write pointers are initialized to zero.
- Gray-coded read and write pointers are initialized to zero.
- Synchronizer registers are initialized to zero.
- The full flag is deasserted.
- The empty flag is asserted.

## 12. Functional Verification

The following test scenarios can be used to verify the functionality of the asynchronous FIFO.

| Test Scenario | Expected Behaviour |
|---|---|
| Reset operation | Full = 0, Empty = 1 |
| Single data write | Data stored at the write address |
| Single data read | Correct data consumed in FIFO order |
| Continuous write | FIFO fills up to its maximum depth |
| Continuous read | FIFO becomes empty |
| Write when full | Write operation is blocked |
| Read when empty | Read pointer advancement is blocked |
| Different clock frequencies | Correct data transfer between clock domains |
| Simultaneous read and write | Independent operation of both clock domains |
| Pointer wrap-around | Correct circular memory addressing |
| Data integrity | Data received in the original write order |

## 13. Design Considerations

- FIFO depth must be a power of two and at least four for the current full detection implementation.
- Gray-coded pointers are synchronized instead of binary pointers.
- The two-stage synchronizer reduces metastability risk but does not completely eliminate it.
- Full and empty flags may have synchronization-related latency.
- Read data is considered valid only when the FIFO is not empty.
- The memory array is not cleared during reset.
- Reset sequencing must be coordinated between both clock domains.
- Appropriate CDC and timing constraints are required for physical implementation.

## 14. Applications

Asynchronous FIFOs are widely used in digital systems where data transfer occurs between independent clock domains.

- FPGA and ASIC designs.
- System-on-Chip (SoC) architectures.
- Processor communication interfaces.
- Digital communication systems.
- Network routers and switches.
- Multimedia and signal processing systems.
- High-speed data acquisition systems.
- Multi-clock digital systems.
- Embedded systems.

## 15. Technical Skills Demonstrated

- Verilog HDL
- RTL Design
- Digital Logic Design
- Asynchronous FIFO Design
- Clock Domain Crossing (CDC)
- Metastability
- Gray Code Encoding
- Two-Stage Flip-Flop Synchronization
- Binary Counter Design
- Sequential and Combinational Logic
- Memory Architecture
- Parameterized Hardware Design
- Modular RTL Development
- Full and Empty Flag Generation

## 16. Future Enhancements

- SystemVerilog-based testbench development.
- Assertion-Based Verification (ABV).
- Functional coverage and constrained-random verification.
- Almost full and almost empty flag implementation.
- FIFO occupancy counter.
- FPGA implementation.
- RTL synthesis and timing analysis.
- Area, power, and performance optimization.
- CDC verification using industry-standard EDA tools.
- Asynchronous reset assertion and synchronous reset deassertion.

## 17. References

- VLSI Verify – Asynchronous FIFO Design.
- Clifford E. Cummings – Simulation and Synthesis Techniques for Asynchronous FIFO Design.
- Verilog HDL and Digital Design concepts.

## 18. Author

**Siddhesh Jamdar**

B.E. Electronics and Telecommunication Engineering

Interests: VLSI, RTL Design, Digital Design, Design Verification, FPGA and ASIC Design.

