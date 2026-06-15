--------------------------------------------------------------------------------
-- Entity: traffic_light_controller
-- Description: An FPGA-based Traffic Light Controller (TLC) with an 
--              Emergency Vehicle Priority Override. Normal sequence is
--              Green -> Yellow -> Red -> Repeat.
--              Emergency signal override transitions to a predefined
--              emergency state (Green on to clear lane).
--              Deactivation transitions safely to Yellow, then Red, then resumes.
-- Standard: VHDL-2008
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity traffic_light_controller is
    generic (
        GREEN_DURATION  : positive := 30; -- Clock cycles for Green state
        YELLOW_DURATION : positive := 5;  -- Clock cycles for Yellow state
        RED_DURATION    : positive := 20  -- Clock cycles for Red state
    );
    port (
        clk       : in  std_logic; -- System clock
        rst       : in  std_logic; -- Synchronous active-high reset
        emergency : in  std_logic; -- Emergency override signal (active-high)
        red       : out std_logic; -- Red light output
        yellow    : out std_logic; -- Yellow light output
        green     : out std_logic  -- Green light output
    );
end entity traffic_light_controller;

architecture rtl of traffic_light_controller is

    -- State enumeration
    type t_state is (STATE_GREEN, STATE_YELLOW, STATE_RED, STATE_EMERGENCY);
    signal current_state : t_state := STATE_RED;
    signal next_state    : t_state := STATE_RED;

    -- Counter for state duration timing
    signal timer : natural := 0;

begin

    -- State register & timer process
    p_fsm_reg : process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                current_state <= STATE_RED;
                timer         <= 0;
            else
                current_state <= next_state;
                
                -- Reset timer on state transition, otherwise increment
                if current_state /= next_state then
                    timer <= 0;
                else
                    timer <= timer + 1;
                end if;
            end if;
        end if;
    end process p_fsm_reg;

    -- Next state combinational logic
    p_fsm_next : process(current_state, timer, emergency)
    begin
        -- Default next state assignment
        next_state <= current_state;

        -- Immediate Emergency Override check
        if emergency = '1' then
            next_state <= STATE_EMERGENCY;
        else
            case current_state is
                when STATE_GREEN =>
                    if timer >= (GREEN_DURATION - 1) then
                        next_state <= STATE_YELLOW;
                    end if;

                when STATE_YELLOW =>
                    if timer >= (YELLOW_DURATION - 1) then
                        next_state <= STATE_RED;
                    end if;

                when STATE_RED =>
                    if timer >= (RED_DURATION - 1) then
                        next_state <= STATE_GREEN;
                    end if;

                when STATE_EMERGENCY =>
                    -- When emergency goes low, transition to yellow first
                    -- to warn any drivers that the green is ending,
                    -- then to red to clear the intersection.
                    if emergency = '0' then
                        next_state <= STATE_YELLOW;
                    end if;

                when others =>
                    next_state <= STATE_RED;
            end case;
        end if;
    end process p_fsm_next;

    -- Output decoding process (combinational)
    p_fsm_outputs : process(current_state)
    begin
        -- Default outputs
        red    <= '0';
        yellow <= '0';
        green  <= '0';

        case current_state is
            when STATE_GREEN =>
                green  <= '1';
                
            when STATE_YELLOW =>
                yellow <= '1';
                
            when STATE_RED =>
                red    <= '1';
                
            when STATE_EMERGENCY =>
                -- For the emergency state, force green light
                -- to allow emergency vehicles to pass safely.
                green  <= '1';
                
            when others =>
                red    <= '1';
        end case;
    end process p_fsm_outputs;

end architecture rtl;
