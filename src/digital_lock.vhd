-- ===================================================================
--  Title       : Digital Combination Lock Game
--  Design      : Simple VHDL implementation for the Basys-3 board
--  Description :
--    This module implements a two-player digital combination lock game. The
--    first player selects a 4-bit lock code using the on-board slide
--    switches SW0-SW3.  The chosen code is displayed on all four seven
--    segment digits as a sequence of '1's and '0's.  Pressing the
--    north push button (BTNU) stores the current switch settings into an
--    internal register, thereby "locking" the code.  The second player
--    then uses the same four switches to guess the code.  Each digit of
--    the display continues to show the current switch settings.  If the
--    guess matches the stored code, LED0 lights to indicate success;
--    otherwise LED0 remains off.  The centre push button (BTNC) may be
--    pressed at any time to reset the game and allow a new code to be
--    entered.
--
--    The seven-segment display driver in this design continuously scans
--    through the four digits.  A small refresh counter generates a 2-bit
--    index that selects the active digit and the corresponding bit from
--    the value to display.  Because the Basys-3 seven-segment display is
--    active-low, both the segment outputs (seg) and the anode selects
--    (an) are driven low to illuminate a segment or enable a digit.  The
--    segment patterns for the digits '0' and '1' are defined as
--    constants near the top of the architecture to make it easy to
--    customise the display.
--
--    To adapt the design so that the display spells words such as "YES"
--    or "NO", simply replace the PATTERN_0 and PATTERN_1 constants with
--    alternative 7-bit values for each character and modify the logic
--    that selects which pattern to use.  The existing code makes it
--    clear where these changes should be applied.
--
-- ===================================================================

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity digital_lock is
    Port (
        clk   : in  std_logic;                          -- 100 MHz system clock
        sw    : in  std_logic_vector(3 downto 0);       -- slide switches for code/guess
        btnU  : in  std_logic;                          -- north button used to log the code
        btnC  : in  std_logic;                          -- centre button used to reset the game
        seg   : out std_logic_vector(6 downto 0);       -- seven-segment cathodes (active low)
        an    : out std_logic_vector(3 downto 0);       -- digit enables (active low)
        led   : out std_logic_vector(7 downto 0)        -- on-board LEDs (only led(0) used)
    );
end entity digital_lock;

architecture rtl of digital_lock is

    --
    -- Segment patterns for displaying the digits '0' and '1' on a seven-segment
    -- display.  Since the Basys-3 uses a common-anode (active-low) display,
    -- a '0' bit turns a segment on and a '1' bit turns it off.  The bit
    constant PATTERN_0 : std_logic_vector(6 downto 0) := "1000000";  -- segments for '0'
    constant PATTERN_1 : std_logic_vector(6 downto 0) := "1111001";  -- segments for '1'

    -- Internal storage for the locked code and game state
    signal code_reg       : std_logic_vector(3 downto 0) := (others => '0');
    signal locked         : std_logic := '0';
    signal btnU_sync      : std_logic := '0';
    signal btnC_sync      : std_logic := '0';
    signal btnU_prev      : std_logic := '0';
    signal btnC_prev      : std_logic := '0';

    -- Refresh counter used to cycle through the four seven-segment digits.  The
    -- most significant two bits of this counter select which digit is active.
    signal refresh_counter : unsigned(19 downto 0) := (others => '0');
    signal digit_select    : std_logic_vector(1 downto 0);

    -- The 4-bit value currently being displayed on the seven-segment digits.
    signal display_bits    : std_logic_vector(3 downto 0);
    signal seg_pattern     : std_logic_vector(6 downto 0);

begin

    ------------------------------------------------------------------------------
    -- Button synchronisation and edge detection
    --
    -- The push buttons on the Basys-3 board are asynchronous to the 100 MHz
    -- system clock.  To reliably detect button presses, synchronise each
    -- button through a pair of flip-flops and detect rising edges.
    process(clk)
    begin
        if rising_edge(clk) then
            -- two-stage synchronisers
            btnU_prev <= btnU_sync;
            btnU_sync <= btnU;
            btnC_prev <= btnC_sync;
            btnC_sync <= btnC;

            -- Detect rising edge of BTNU: log the current code when unlocked
            if btnU_prev = '0' and btnU_sync = '1' then
                if locked = '0' then
                    code_reg <= sw;      -- store the code
                    locked   <= '1';     -- game moves to guessing state
                end if;
            end if;

            -- Detect rising edge of BTNC: reset the game at any time
            if btnC_prev = '0' and btnC_sync = '1' then
                locked   <= '0';         -- return to code selection state
                code_reg <= (others => '0');
            end if;
        end if;
    end process;

    ------------------------------------------------------------------------------
    -- Determine which 4-bit value should be shown on the seven-segment display
    --
    -- While the game is unlocked (locked = '0') the first player is setting
    -- the code; therefore display the current switch positions.  Once locked
    -- (locked = '1'), the second player is guessing; continue to display the
    -- current switch positions so that the guess is visible.
    display_bits <= sw;

    ------------------------------------------------------------------------------
    -- Refresh counter to multiplex the four seven-segment digits
    --
    -- Increment a free-running counter on every clock.  The two MSBs form
    -- a 2-bit index that cycles through 0-3 approximately every 2.6 ms
    -- (assuming a 100 MHz input clock and a 20-bit counter).  This index
    -- selects which digit to activate and which bit from display_bits to
    -- present on seg.
    process(clk)
    begin
        if rising_edge(clk) then
            refresh_counter <= refresh_counter + 1;
        end if;
    end process;
    digit_select <= std_logic_vector(refresh_counter(19 downto 18));

    ------------------------------------------------------------------------------
    -- Generate anode control signals
    --
    -- an is active low.  Exactly one bit is driven low at any given time to
    -- select the corresponding digit.  The mapping below enables the
    -- rightmost digit (an0) when digit_select = "00" and the leftmost digit
    -- (an3) when digit_select = "11".
    with digit_select select
        an <= "1110" when "00",  -- enable digit 0
              "1101" when "01",  -- enable digit 1
              "1011" when "10",  -- enable digit 2
              "0111" when others; -- enable digit 3

    ------------------------------------------------------------------------------
    -- Select the appropriate segment pattern for the current digit
    --
    -- Each digit displays a single bit of display_bits.  A '1' bit maps to
    -- PATTERN_1 and a '0' bit maps to PATTERN_0.  Modify this process to
    -- substitute other patterns (e.g. letters) if desired.
    process(display_bits, digit_select)
    begin
        case digit_select is
            when "00" =>
                if display_bits(0) = '1' then
                    seg_pattern <= PATTERN_1;
                else
                    seg_pattern <= PATTERN_0;
                end if;
            when "01" =>
                if display_bits(1) = '1' then
                    seg_pattern <= PATTERN_1;
                else
                    seg_pattern <= PATTERN_0;
                end if;
            when "10" =>
                if display_bits(2) = '1' then
                    seg_pattern <= PATTERN_1;
                else
                    seg_pattern <= PATTERN_0;
                end if;
            when others =>
                if display_bits(3) = '1' then
                    seg_pattern <= PATTERN_1;
                else
                    seg_pattern <= PATTERN_0;
                end if;
        end case;
    end process;
    seg <= seg_pattern;

    ------------------------------------------------------------------------------
    -- LED output
    --
    -- Light LED0 when the game is locked and the guess (sw) exactly matches
    -- the stored code.  All other LEDs remain off.  If you wish to use more
    -- LEDs for debugging or additional feedback, expand the vector and assign
    -- values accordingly here.
    led <= (0 => '1', others => '0') when (locked = '1' and sw = code_reg) else
           (others => '0');

end architecture rtl;
