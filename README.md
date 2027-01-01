
# AXI4-to-AHB-Lite Protocol Bridge

A Verilog RTL implementation of an **AXI4-to-AHB-Lite protocol bridge** that allows two AXI4 master interfaces to access an AHB-Lite slave subsystem through a shared conversion path.

The project focuses on AMBA protocol adaptation, arbitration, address decoding, transaction-context tracking, burst handling, data-width adaptation, and simulation-based functional verification.

## Overview

AXI4 and AHB-Lite use different transaction and handshake mechanisms. AXI4 has five independent channels and supports burst-based transactions, while AHB-Lite uses a pipelined address/control and data transfer structure. This bridge coordinates the two interfaces and converts supported AXI requests into AHB-Lite transfers.

- **Project Type:** Digital Design / SoC Interconnect
- **HDL:** Verilog
- **Simulation:** AMD Xilinx Vivado Simulator (XSim)
- **Architecture:** Two AXI4 masters sharing an AHB-Lite conversion path

## Key Features

- Two AXI4 master request interfaces.
- Arbitration to control access to the shared bridge.
- Address decoding for AHB-Lite target selection.
- Outstanding-transaction context tracking for response association.
- Burst adaptation between AXI4 and AHB-Lite transfer sequences.
- Data-width adaptation for the configured 32-bit AXI-side to 16-bit AHB-side path.
- AHB master control and transfer sequencing.
- AXI read and write response generation.
- Integrated RTL testbench for end-to-end simulation.

> **Implementation Note:** The exact supported burst types, outstanding depth, address map, alignment rules, and error-handling behavior are determined by the RTL configuration. Confirm these against the source code before treating them as supported features.

## Architecture

The bridge is organized into the following functional blocks:

1. **AXI4 Master 1 and Master 2** – Generate independent read and write requests.
2. **AXI Arbiter** – Selects an eligible master request for the shared conversion path.
3. **Address Decoder** – Decodes the accepted address and selects the target region.
4. **Outstanding Transaction Tracker** – Retains the source-master and transaction context required for response routing.
5. **Burst Adapter** – Converts supported AXI burst information into the required sequence of AHB-Lite transfers.
6. **Data-Width Adapter** – Adapts data between the configured AXI and AHB bus widths.
7. **AXI-to-AHB Converter** – Coordinates request capture, transfer sequencing, completion and response generation.
8. **AHB Master** – Drives AHB-Lite address, control and write-data signals.
9. **AHB Slave** – Target memory/peripheral model used for the integrated design and simulation.

### Block Diagram

```mermaid
flowchart LR
    M1["AXI4 Master 1"]
    M2["AXI4 Master 2"]
    ARB["AXI Arbiter"]
    DEC["Address Decoder"]
    TRK["Outstanding Transaction Tracker"]
    BURST["Burst Adapter"]
    WIDTH["Data-Width Adapter"]
    CONV["AXI-to-AHB Converter"]
    AHBM["AHB-Lite Master"]
    S0["AHB-Lite Slave 0"]
    S1["AHB-Lite Slave 1"]

    M1 --> ARB
    M2 --> ARB
    ARB --> DEC
    ARB --> TRK
    DEC --> BURST
    TRK --> CONV
    BURST --> CONV
    WIDTH --> CONV
    CONV --> AHBM
    AHBM --> S0
    AHBM --> S1
    S0 --> AHBM
    S1 --> AHBM
    AHBM --> CONV
    CONV --> M1
    CONV --> M2
```

## Transaction Flow

### Write Transaction

1. An AXI4 master presents a write address on the AW channel.
2. The arbiter selects the request and the bridge captures the transaction context.
3. Write data is accepted through the W channel.
4. The address decoder selects the target; the adaptation logic prepares the AHB transfer or transfers.
5. The AHB master drives the address/control phase and the corresponding write-data phase.
6. The bridge waits for AHB completion using `HREADY` and checks `HRESP`.
7. The bridge generates the AXI write response and routes it to the requesting master.
8. The response is completed when the corresponding `BVALID`/`BREADY` handshake occurs.

### Read Transaction

1. An AXI4 master presents a read address on the AR channel.
2. The arbiter selects the request and the bridge stores the transaction context.
3. The address decoder selects the target and the adaptation logic prepares the AHB read transfer sequence.
4. The AHB master issues the transfer and waits for `HREADY`.
5. Read data is captured from `HRDATA` and assembled as required by the data-width adapter.
6. The bridge generates the AXI read response and routes it to the requesting master.
7. The read response is completed through the `RVALID`/`RREADY` handshake.

## Important Interface Signals

| Interface | Important Signals | Purpose |
|---|---|---|
| AXI Write Address | `AWADDR`, `AWLEN`, `AWSIZE`, `AWBURST`, `AWVALID`, `AWREADY` | Write address and attributes |
| AXI Write Data | `WDATA`, `WSTRB`, `WLAST`, `WVALID`, `WREADY` | Write payload and byte strobes |
| AXI Write Response | `BID`, `BRESP`, `BVALID`, `BREADY` | Write completion |
| AXI Read Address | `ARADDR`, `ARLEN`, `ARSIZE`, `ARBURST`, `ARVALID`, `ARREADY` | Read address and attributes |
| AXI Read Data | `RID`, `RDATA`, `RRESP`, `RLAST`, `RVALID`, `RREADY` | Read data and completion |
| AHB-Lite Master | `HADDR`, `HTRANS`, `HWRITE`, `HSIZE`, `HBURST`, `HWDATA` | AHB address, control and write data |
| AHB-Lite Response | `HRDATA`, `HREADY`, `HRESP` | Read data, transfer completion and status |

## RTL Modules

| Module / Block | Responsibility |
|---|---|
| `axi_master_1` | First AXI4 master interface |
| `axi_master_2` | Second AXI4 master interface |
| `axi_arbiter` | Request arbitration |
| `address_decoder` | Address-region selection |
| `outstanding_tracker` | Transaction-context tracking |
| `data_width_adapter` | Data-width conversion |
| `burst_adapter` | Burst adaptation |
| `axi_to_ahb_converter` | Protocol conversion control |
| `ahb_master` | AHB-Lite master interface |
| `ahb_slave` | AHB-Lite slave / memory model |
| `axi_ahb_top` | Top-level integration |
| `tb_axi_ahb_integrated` | Integrated verification testbench |

## Simulation and Verification

The integrated RTL was simulated using **Vivado XSim**.

The previously recorded integrated simulation summary reported:

| Verification Item | Recorded Result |
|---|---|
| Master 1 write response | PASS |
| Master 2 write response | PASS |
| Read-back data check | PASS |
| Simulation duration | 1000 ns |

These results apply to the stimulus in the recorded simulation. They should not be interpreted as proof that every AXI4/AHB-Lite corner case has been verified.

### Recommended Additional Tests

- Simultaneous requests from both masters and arbitration behavior.
- Back-to-back read and write transactions.
- AHB wait-state insertion and `HREADY` handling.
- Supported AXI burst types, lengths and boundary conditions.
- Partial write strobes and byte-lane mapping.
- Invalid or unmapped address accesses.
- AHB error response handling and AXI response mapping.
- AXI response backpressure using `BREADY` and `RREADY`.
- Data-width conversion for all supported transfer sizes and alignments.

## Running the Simulation

1. Clone or download this repository.
2. Open the RTL project in AMD Xilinx Vivado.
3. Add the Verilog design files to **Design Sources**.
4. Add the integrated testbench to **Simulation Sources**.
5. Set the integrated testbench as the simulation top.
6. Run **Behavioral Simulation**.
7. Inspect the console output and waveforms for AXI handshakes, AHB transfers, returned data and response routing.

The exact file list and top-module name should match the source files committed to this repository.

## Tools and Technologies

- Verilog HDL
- AMD Xilinx Vivado
- Vivado XSim
- AMBA AXI4 protocol
- AMBA AHB-Lite protocol

## Limitations and Future Work

The current project report records basic integrated write and read-back verification. Further work can strengthen coverage and implementation confidence:

- Expand directed and constrained-random verification.
- Verify all implemented burst and transfer-size combinations.
- Add comprehensive wait-state, error and invalid-address tests.
- Check arbitration fairness under sustained contention.
- Verify response ordering and transaction-ID association under the supported concurrency model.
- Run synthesis and static timing analysis to report area and timing.
- Add assertions or formal checks for handshake stability and response integrity.

## References

1. ARM Ltd., *AMBA AXI and ACE Protocol Specification*, ARM IHI 0022D.
2. ARM Ltd., *AMBA AHB-Lite Protocol Specification*.
3. AMD Xilinx, *Vivado Design Suite User Guide: Logic Simulation (UG900)*.

## Author

JAKKULA NAVEEN  
Electronics and Communication Engineering  
JNTUH

---

If you find this project useful, feel free to explore the RTL modules, simulation testbench and verification results in this repository.
