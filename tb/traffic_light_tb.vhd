--------------------------------------------------------------------------------
-- Testbench: traffic_light_tb
-- Description: Complete simulation testbench for traffic_light_controller.
--              Verifies normal states, transitions, emergency override
--              assertion, emergency override release safety sequence,
--              and asserts correct outputs.
-- Standard: VHDL-2008
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all; -- Required for VHDL-2008 finish

entity traffic_light_tb is
end entity traffic_light_tb;

architecture sim of traffic_light_tb is

    -- Constant definitions for design parameters
    constant GREEN_D  : positive := 6;
    constant YELLOW_D : positive := 3;
    constant RED_D    : positive := 5;
    constant CLK_PERIOD : time := 10 ns;

    -- UUT signals
    signal clk       : std_logic := '0';
    signal rst       : std_logic := '0';
    signal emergency : std_logic := '0';
    signal red       : std_logic;
    signal yellow    : std_logic;
    signal green     : std_logic;

    -- Simulation control
    signal sim_done  : boolean := false;

begin

    -- Instantiate the Unit Under Test (UUT)
    uut : entity work.traffic_light_controller
        generic map (
            GREEN_DURATION  => GREEN_D,
            YELLOW_DURATION => YELLOW_D,
            RED_DURATION    => RED_D
        )
        port map (
            clk       => clk,
            rst       => rst,
            emergency => emergency,
            red       => red,
            yellow    => yellow,
            green     => green
        );

    -- Clock generation process
    p_clk_gen : process
    begin
        while not sim_done loop
            clk <= '0';
            wait for CLK_PERIOD / 2;
            clk <= '1';
            wait for CLK_PERIOD / 2;
        end loop;
        wait;
    end process p_clk_gen;

    -- Stimulus process
    p_stimulus : process
        -- Helper procedure to wait for a number of clock cycles
        procedure wait_cycles(n : in positive) is
        begin
            for i in 1 to n loop
                wait until rising_edge(clk);
            end loop;
        end procedure wait_cycles;

        -- Helper procedure to wait 1 ns (settling time) and assert outputs
        procedure assert_state(r, y, g : in std_logic; msg : in string) is
        begin
            wait for 1 ns;
            assert (red = r and yellow = y and green = g)
                report msg severity failure;
        end procedure assert_state;
    begin
        ---------------------------------------------------------
        -- Scenario 1: Reset Behavior
        ---------------------------------------------------------
        report "Starting Scenario 1: System Reset Validation";
        rst <= '1';
        emergency <= '0';
        wait_cycles(2);
        
        -- Assert outputs under reset
        assert_state('1', '0', '0', "Error: Reset outputs incorrect!");
        
        -- Release Reset
        rst <= '0';
        wait until rising_edge(clk); -- transition to next_state (which is current_state at rst release)

        ---------------------------------------------------------
        -- Scenario 2: Normal Traffic Sequence
        ---------------------------------------------------------
        report "Starting Scenario 2: Normal Sequence Loop";
        
        -- In Red state (duration RED_D = 5)
        -- We just consumed 1 cycle. Check remaining 4 cycles of Red state.
        for i in 1 to 4 loop
            assert_state('1', '0', '0', "Error: Expected RED state at cycle " & integer'image(i));
            wait until rising_edge(clk);
        end loop;
        
        -- Transitions to Green (duration GREEN_D = 6)
        report "Transitioned to GREEN state";
        for i in 1 to 6 loop
            assert_state('0', '0', '1', "Error: Expected GREEN state at cycle " & integer'image(i));
            wait until rising_edge(clk);
        end loop;
        
        -- Transitions to Yellow (duration YELLOW_D = 3)
        report "Transitioned to YELLOW state";
        for i in 1 to 3 loop
            assert_state('0', '1', '0', "Error: Expected YELLOW state at cycle " & integer'image(i));
            wait until rising_edge(clk);
        end loop;

        -- Returns to Red
        assert_state('1', '0', '0', "Error: Expected return to RED state");

        ---------------------------------------------------------
        -- Scenario 3: Emergency Override during GREEN
        ---------------------------------------------------------
        report "Starting Scenario 3: Emergency Override during GREEN";
        wait_cycles(2); -- Stay in Red for a bit
        wait until rising_edge(clk); -- Transition to Green
        
        -- We are in Green state. Wait 2 cycles then assert emergency.
        wait_cycles(2);
        emergency <= '1';
        wait until rising_edge(clk); -- state should update to STATE_EMERGENCY
        
        -- Verify emergency state outputs (Green should be forced active)
        assert_state('0', '0', '1', "Error: Emergency state outputs incorrect!");
            
        wait_cycles(4); -- stay in emergency override for 4 more clock cycles
        assert_state('0', '0', '1', "Error: Outputs changed during active emergency override!");

        -- Release emergency override
        emergency <= '0';
        wait until rising_edge(clk); -- transition to next state

        -- Once emergency is '0', FSM must transition to YELLOW first (safe return)
        report "Emergency released, verifying safe transition to YELLOW";
        for i in 1 to 3 loop
            assert_state('0', '1', '0', "Error: Expected safe YELLOW state after emergency release");
            wait until rising_edge(clk);
        end loop;

        -- Then transition to RED (safe stop)
        report "Transitioned to RED state after safe YELLOW";
        for i in 1 to 5 loop
            assert_state('1', '0', '0', "Error: Expected RED state after emergency-cleared YELLOW");
            wait until rising_edge(clk);
        end loop;

        ---------------------------------------------------------
        -- Scenario 4: Emergency Override during RED
        ---------------------------------------------------------
        report "Starting Scenario 4: Emergency Override during RED";
        -- Currently in Green (1st cycle of Green)
        wait_cycles(6); -- complete Green (6) and switch to Yellow
        wait_cycles(3); -- complete Yellow (3) and switch to Red
        
        -- Now in Red. Wait 2 cycles then assert emergency.
        wait_cycles(2);
        emergency <= '1';
        wait until rising_edge(clk); -- state transitions to STATE_EMERGENCY

        -- Verify override to Green (for emergency vehicle priority)
        assert_state('0', '0', '1', "Error: Emergency override did not force green state from RED!");

        wait_cycles(3);
        emergency <= '0';
        wait until rising_edge(clk); -- transition to safe next state

        -- Once emergency is '0', FSM transitions to YELLOW
        report "Emergency released from RED, verifying safe transition to YELLOW";
        for i in 1 to 3 loop
            assert_state('0', '1', '0', "Error: Expected safe YELLOW state after emergency release");
            wait until rising_edge(clk);
        end loop;

        -- Then transition to RED
        report "Transitioned to RED state after safe YELLOW";
        for i in 1 to 5 loop
            assert_state('1', '0', '0', "Error: Expected RED state");
            wait until rising_edge(clk);
        end loop;

        -- Check transition back to Green
        wait until rising_edge(clk);
        assert_state('0', '0', '1', "Error: Expected transition back to normal GREEN state");

        ---------------------------------------------------------
        -- Simulation Completion
        ---------------------------------------------------------
        report "All simulation tests passed successfully!";
        sim_done <= true;
        finish; -- Terminate simulation (VHDL-2008)
        wait;
    end process p_stimulus;

end architecture sim;
