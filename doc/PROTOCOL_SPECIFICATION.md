## SPI Protocol Specification

### Overview
Serial Peripheral Interface (SPI) is a synchronous serial protocol for short-distance communication between microcontroller and peripheral devices.

**Key Characteristics**:
- Synchronous, 4-wire protocol
- Master-Slave architecture
- Half-duplex or full-duplex operation
- Maximum frequency: >100MHz (design dependent)
- 3.3V or 5V signaling

### Signal Definitions

#### Signals
| Signal | Direction (Master) | Description |
|--------|-------------------|-------------|
| SCLK | Output | Serial Clock |
| MOSI | Output | Master Out, Slave In |
| MISO | Input | Master In, Slave Out |
| CS_N | Output | Chip Select (active low) |

#### Voltage Levels
- Logic High: 3.3V or 5.0V
- Logic Low: 0.0V
- Drive Strength: Configured per application

### Operating Modes

#### Mode 0 (CPOL=0, CPHA=0)
- Idle state: SCLK low
- First edge (rising): MOSI setup time
- Capture: On rising edge
- Data change: On falling edge

```
        ___     ___     ___
  SCLK    |___|   |___|   |___
  
  MOSI  ----X-----|-------X-----
           Setup   Hold   Setup
  
  MISO  ----|-----X-------X-----
           Hold   Setup   Hold
```

#### Mode 1 (CPOL=0, CPHA=1)
- Idle state: SCLK low
- Data setup: Before rising edge
- Capture: On falling edge
- Data change: On rising edge

#### Mode 2 (CPOL=1, CPHA=0)
- Idle state: SCLK high
- First edge (falling): MOSI setup time
- Capture: On falling edge
- Data change: On rising edge

#### Mode 3 (CPOL=1, CPHA=1)
- Idle state: SCLK high
- Data setup: Before falling edge
- Capture: On rising edge
- Data change: On falling edge

### Timing Specifications

#### Clock Timing (100MHz System Clock, CLOCK_DIV=4)
```
System Clock Period: 10ns
SCLK Period: 80ns (12.5MHz)
Setup Time (Ts): 10ns
Hold Time (Th): 10ns
Maximum Propagation Delay: 2ns
```

#### Frame Timing
```
CS_N Assertion to SCLK Edge: >5ns
SCLK Edge to MOSI/MISO Change: <2ns
MOSI/MISO Stable Duration: >10ns
CS_N de-assertion after SCLK: >10ns
```

### Transfer Protocol

#### Single Byte Transfer Sequence

1. **Idle State**
   ```
   SCLK:  Idle level
   MOSI:  Undefined
   MISO:  High-Z (Slave)
   CS_N:  High
   ```

2. **CS Assertion**
   ```
   CS_N:  Falls to 0
   Delay: >0ns (async)
   ```

3. **Clock and Data Phase** (8 cycles for 8-bit data)
   ```
   For each bit (MSB first):
     Master:
       - Setup MOSI for bit
       - Assert/de-assert SCLK
     Slave:
       - Reads MOSI
       - Sets MISO for response bit
   ```

4. **CS De-assertion**
   ```
   After 8 SCLK edges:
   CS_N:  Rises to 1
   MOSI:  Released
   MISO:  Released (High-Z)
   ```

#### Multi-Byte Transfer
```
Byte 1:  CS_N low
         8 SCLK pulses
         Transfer byte 1
         
Byte 2:  CS_N stays low (or brief pulse)
         8 SCLK pulses
         Transfer byte 2
         
         ... repeat for more bytes ...
         
Last:    CS_N rises
```

### Protocol Rules

#### Master Responsibilities
1. Generate SCLK at configured frequency
2. Assert CS_N before transfer
3. Place data on MOSI before clock edge
4. Sample MISO after appropriate delay
5. De-assert CS_N after transfer

#### Slave Responsibilities
1. Synchronize incoming clock (SCLK)
2. Sample MOSI on appropriate edge
3. Place response data on MISO
4. Release MISO when CS_N de-asserts

#### Timing Constraints
```
Setup Time: MOSI valid before clock edge ≥ Ts
Hold Time: MOSI stable after clock edge ≥ Th
Propagation Delay: Master to Slave ≤ Tpd
```

### Data Format

#### MSB First (Standard)
```
Byte = [b7, b6, b5, b4, b3, b2, b1, b0]
Transmission order: b7 → b6 → b5 → ... → b0
```

#### LSB First
```
Byte = [b0, b1, b2, b3, b4, b5, b6, b7]
Transmission order: b0 → b1 → b2 → ... → b7
```

### Error Conditions

#### Protocol Violations
1. **CS Too Short**: Fewer than expected clock cycles
2. **SCLK Glitch**: Unexpected clock transitions
3. **Data Violation**: MOSI/MISO change during hold time
4. **Timing Violation**: Setup/hold time violations

#### Detection Methods
- Cycle counter validation
- Edge detection monitoring
- Signal stability checking
- Timing assertion verification

### Mode Selection Matrix

| Application | Recommended | Reason |
|-------------|-------------|--------|
| Flash/EEPROM | Mode 0, 3 | Most common devices |
| ADC/DAC | Mode 0, 1 | Configurable |
| UART Bridge | Mode 0 | Standard |
| Sensor | Any | Application specific |

### Design Parameters

#### Configurable via Parameters
```systemverilog
DATA_WIDTH  = 8           // 8, 16, 32 bits
CLOCK_DIV   = 4           // Adjust SPI frequency
MODE        = 0           // 0, 1, 2, 3
LSB_FIRST   = 0           // 0=MSB, 1=LSB
```

#### Fixed Parameters
```systemverilog
CS_N        // Active low
SCLK        // Bidirectional reference
MOSI        // Master to Slave
MISO        // Slave to Master
```

### State Diagram

#### Master State Machine
```
           ┌─────────────────┐
           │     IDLE        │
           │ SCLK=CPOL       │
           │ CS_N=1          │
           └────────┬────────┘
                    │
                    │ start_transfer=1
                    ▼
           ┌─────────────────┐
           │     ACTIVE      │
           │ Generate SCLK   │
           │ Assert CS_N     │
           │ Shift data      │
           └────────┬────────┘
                    │
                    │ 8 bits transferred
                    ▼
           ┌─────────────────┐
           │     DONE        │
           │ CS_N=0          │
           │ Release signals │
           └────────┬────────┘
                    │
                    │ Reset
                    ▼
           ┌─────────────────┐
           │     IDLE        │
           └─────────────────┘
```

### Verification Checklist

- [ ] All 4 SPI modes functional
- [ ] Correct clock phase and polarity
- [ ] Setup/hold times met
- [ ] CS timing verified
- [ ] Data integrity verified
- [ ] Edge cases tested
- [ ] Protocol violations detected
- [ ] Coverage metrics met

### References

**Standards**:
- SPI Bus Specification (Rev 3.0)
- Motorola SPI Protocol
- Philips SPI Protocol

**Common Applications**:
- Flash Memory (SPI EEPROM)
- Analog Converters (DAC/ADC)
- Sensors (Temperature, Accelerometer)
- Communication (WiFi, Bluetooth)

**Industry Resources**:
- Microchip SPI Documentation
- TI SPI Protocol Guide
- Maxim SPI Interface Notes
