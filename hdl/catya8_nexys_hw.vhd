library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity catya8_nexys_hw is
  port (
    CLK100MHZ : in  std_logic;

    SW   : in  std_logic_vector(15 downto 0);
    LED  : out std_logic_vector(15 downto 0);

    BTNC : in  std_logic;
    BTNU : in  std_logic;
    BTND : in  std_logic;
    BTNL : in  std_logic;
    BTNR : in  std_logic;

    CA   : out std_logic;
    CB   : out std_logic;
    CC   : out std_logic;
    CD   : out std_logic;
    CE   : out std_logic;
    CF   : out std_logic;
    CG   : out std_logic;
    DP   : out std_logic;
    AN   : out std_logic_vector(7 downto 0)
  );
end entity;

architecture rtl of catya8_nexys_hw is

  ---------------------------------------------------------------------------
  -- Modos
  ---------------------------------------------------------------------------

  constant MODE_PROGRAM : std_logic_vector(1 downto 0) := "00";
  constant MODE_RUN     : std_logic_vector(1 downto 0) := "01";
  constant MODE_DEBUG   : std_logic_vector(1 downto 0) := "10";

  signal mode : std_logic_vector(1 downto 0) := MODE_PROGRAM;

  ---------------------------------------------------------------------------
  -- Clock enables
  --
  -- CPU/UI: 500 Hz
  -- 100 MHz / 500 Hz = 200000
  --
  -- Display mux:
  -- 8 kHz total -> 1 kHz por digito
  -- 100 MHz / 8000 Hz = 12500
  ---------------------------------------------------------------------------

  constant CPU_DIV_MAX : integer := 199999;
  constant MUX_DIV_MAX : integer := 12499;

  signal cpu_div_count : integer range 0 to CPU_DIV_MAX := 0;
  signal mux_div_count : integer range 0 to MUX_DIV_MAX := 0;

  signal tick_500hz : std_logic := '0';
  signal mux_tick   : std_logic := '0';

  ---------------------------------------------------------------------------
  -- Programador
  ---------------------------------------------------------------------------

  signal prog_addr       : unsigned(7 downto 0) := (others => '0');
  signal prog_we         : std_logic := '0';
  signal prog_write_addr : std_logic_vector(7 downto 0) := x"00";
  signal prog_write_data : std_logic_vector(7 downto 0) := x"00";
  signal prog_view_data  : std_logic_vector(7 downto 0);

  ---------------------------------------------------------------------------
  -- CPU
  ---------------------------------------------------------------------------

  signal cpu_reset  : std_logic := '0';
  signal cpu_enable : std_logic := '0';

  signal program_mode_s : std_logic;

  ---------------------------------------------------------------------------
  -- Botões amostrados a 500 Hz
  ---------------------------------------------------------------------------

  signal prev_btnc : std_logic := '0';
  signal prev_btnu : std_logic := '0';
  signal prev_btnd : std_logic := '0';
  signal prev_btnl : std_logic := '0';
  signal prev_btnr : std_logic := '0';

  ---------------------------------------------------------------------------
  -- Debug / periféricos
  ---------------------------------------------------------------------------

  signal display_data : std_logic_vector(15 downto 0);
  signal led_data     : std_logic_vector(13 downto 0);

  signal debug_a  : std_logic_vector(7 downto 0);
  signal debug_d  : std_logic_vector(7 downto 0);
  signal debug_pc : std_logic_vector(7 downto 0);
  signal debug_ir : std_logic_vector(7 downto 0);
  signal debug_z  : std_logic;

  ---------------------------------------------------------------------------
  -- Display
  ---------------------------------------------------------------------------

  signal mux_digit : unsigned(2 downto 0) := (others => '0');
  signal nibble    : std_logic_vector(3 downto 0);
  signal seg       : std_logic_vector(6 downto 0);

begin

  ---------------------------------------------------------------------------
  -- Clock enable de 500 Hz
  ---------------------------------------------------------------------------

  process(CLK100MHZ)
  begin
    if rising_edge(CLK100MHZ) then

      tick_500hz <= '0';

      if cpu_div_count = CPU_DIV_MAX then
        cpu_div_count <= 0;
        tick_500hz <= '1';
      else
        cpu_div_count <= cpu_div_count + 1;
      end if;

    end if;
  end process;


  ---------------------------------------------------------------------------
  -- Clock enable para multiplexação do display
  ---------------------------------------------------------------------------

  process(CLK100MHZ)
  begin
    if rising_edge(CLK100MHZ) then

      mux_tick <= '0';

      if mux_div_count = MUX_DIV_MAX then
        mux_div_count <= 0;
        mux_tick <= '1';
      else
        mux_div_count <= mux_div_count + 1;
      end if;

    end if;
  end process;


  ---------------------------------------------------------------------------
  -- Controle PROGRAM / RUN / DEBUG
  --
  -- Toda a interface humana é amostrada a 500 Hz.
  ---------------------------------------------------------------------------

  process(CLK100MHZ)
  begin
    if rising_edge(CLK100MHZ) then

      prog_we    <= '0';
      cpu_reset  <= '0';
      cpu_enable <= '0';

      if tick_500hz = '1' then

        ---------------------------------------------------------------------
        -- BTNL: PROGRAM, endereço 00
        ---------------------------------------------------------------------

        if BTNL = '1' and prev_btnl = '0' then
          mode <= MODE_PROGRAM;
          prog_addr <= (others => '0');
        end if;

        ---------------------------------------------------------------------
        -- BTNR: RUN e reset da CPU
        ---------------------------------------------------------------------

        if BTNR = '1' and prev_btnr = '0' then
          mode <= MODE_RUN;
          cpu_reset <= '1';
        end if;

        case mode is

          -------------------------------------------------------------------
          -- PROGRAM
          -------------------------------------------------------------------

          when MODE_PROGRAM =>

            if BTNU = '1' and prev_btnu = '0' then
              prog_addr <= prog_addr + 1;
            end if;

            if BTND = '1' and prev_btnd = '0' then
              prog_addr <= prog_addr - 1;
            end if;

            if BTNC = '1' and prev_btnc = '0' then
              prog_write_addr <= std_logic_vector(prog_addr);
              prog_write_data <= SW(7 downto 0);

              prog_we <= '1';

              prog_addr <= prog_addr + 1;
            end if;

          -------------------------------------------------------------------
          -- RUN
          -------------------------------------------------------------------

          when MODE_RUN =>

            -- Uma instrução por tick de 500 Hz
            cpu_enable <= '1';

            -- BTNC entra em DEBUG e reinicia a CPU
            if BTNC = '1' and prev_btnc = '0' then
              mode <= MODE_DEBUG;
              cpu_reset <= '1';
              cpu_enable <= '0';
            end if;

          -------------------------------------------------------------------
          -- DEBUG
          -------------------------------------------------------------------

          when MODE_DEBUG =>

            -- CPU permanece parada.
            -- BTNC = uma instrução.
            if BTNC = '1' and prev_btnc = '0' then
              cpu_enable <= '1';
            end if;

          when others =>
            mode <= MODE_PROGRAM;

        end case;

        -- estados anteriores dos botões
        prev_btnc <= BTNC;
        prev_btnu <= BTNU;
        prev_btnd <= BTND;
        prev_btnl <= BTNL;
        prev_btnr <= BTNR;

      end if;
    end if;
  end process;


  ---------------------------------------------------------------------------
  -- Sinal intermediário para compatibilidade VHDL-2008/93
  ---------------------------------------------------------------------------

  program_mode_s <= '1' when mode = MODE_PROGRAM else '0';


  ---------------------------------------------------------------------------
  -- CATYA-8 core
  ---------------------------------------------------------------------------

  u_catya8 : entity work.catya8_core
    port map (
      clk            => CLK100MHZ,

      program_mode   => program_mode_s,

      prog_we        => prog_we,
      prog_addr      => prog_write_addr,
      prog_data      => prog_write_data,

      prog_view_addr => std_logic_vector(prog_addr),
      prog_view_data => prog_view_data,

      cpu_reset      => cpu_reset,
      cpu_enable     => cpu_enable,

      switch_in      => SW,
      display_out    => display_data,
      led_out        => led_data,

      debug_a        => debug_a,
      debug_d        => debug_d,
      debug_pc       => debug_pc,
      debug_ir       => debug_ir,
      debug_z        => debug_z
    );


  ---------------------------------------------------------------------------
  -- LEDs
  ---------------------------------------------------------------------------

  process(mode, led_data)
  begin
    LED <= (others => '0');
    LED(13 downto 0) <= led_data;

    if mode = MODE_PROGRAM then
      case mux_digit is
        -- DD: byte nos switches
        when "000" =>
          nibble <= SW(3 downto 0);
          AN(0) <= '0';

        when "001" =>
          nibble <= SW(7 downto 4);
          AN(1) <= '0';

        -- espaco
        when "010" =>
          null;

        -- MM: byte ja gravado
        when "011" =>
          nibble <= prog_view_data(3 downto 0);
          AN(3) <= '0';

        when "100" =>
          nibble <= prog_view_data(7 downto 4);
          AN(4) <= '0';

        -- espaco
        when "101" =>
          null;

        -- AA: endereco atual
        when "110" =>
          nibble <= std_logic_vector(prog_addr(3 downto 0));
          AN(6) <= '0';

        when "111" =>
          nibble <= std_logic_vector(prog_addr(7 downto 4));
          AN(7) <= '0';

        when others =>
          null;
      end case;

    elsif mode = MODE_RUN then
      LED(15 downto 14) <= "10";
    else
      LED(15 downto 14) <= "11";
    end if;
  end process;


  ---------------------------------------------------------------------------
  -- Índice do display
  ---------------------------------------------------------------------------

  process(CLK100MHZ)
  begin
    if rising_edge(CLK100MHZ) then
      if mux_tick = '1' then
        mux_digit <= mux_digit + 1;
      end if;
    end if;
  end process;


  ---------------------------------------------------------------------------
  -- Conteúdo dos 8 displays
  --
  -- PROGRAM:
  --   [A1][A0][  ][  ][M1][M0][D1][D0]
  --
  -- RUN:
  --   [  ][  ][  ][  ][S3][S2][S1][S0]
  --
  -- DEBUG:
  --   [A1][A0][D1][D0][P1][P0][I1][I0]
  ---------------------------------------------------------------------------

  process(
    mux_digit,
    mode,
    prog_addr,
    prog_view_data,
    SW,
    display_data,
    debug_a,
    debug_d,
    debug_pc,
    debug_ir
  )
  begin

    AN <= (others => '1');
    nibble <= x"0";

    if mode = MODE_PROGRAM then

      case mux_digit is

        when "000" =>
          nibble <= SW(3 downto 0);
          AN(0) <= '0';

        when "001" =>
          nibble <= SW(7 downto 4);
          AN(1) <= '0';

        when "010" =>
          nibble <= prog_view_data(3 downto 0);
          AN(2) <= '0';

        when "011" =>
          nibble <= prog_view_data(7 downto 4);
          AN(3) <= '0';

        when "100" =>
          null;

        when "101" =>
          null;

        when "110" =>
          nibble <= std_logic_vector(prog_addr(3 downto 0));
          AN(6) <= '0';

        when others =>
          nibble <= std_logic_vector(prog_addr(7 downto 4));
          AN(7) <= '0';

      end case;

    elsif mode = MODE_RUN then

      case mux_digit is

        when "000" =>
          nibble <= display_data(3 downto 0);
          AN(0) <= '0';

        when "001" =>
          nibble <= display_data(7 downto 4);
          AN(1) <= '0';

        when "010" =>
          nibble <= display_data(11 downto 8);
          AN(2) <= '0';

        when "011" =>
          nibble <= display_data(15 downto 12);
          AN(3) <= '0';

        when others =>
          null;

      end case;

    else -- DEBUG

      case mux_digit is

        when "000" =>
          nibble <= debug_ir(3 downto 0);
          AN(0) <= '0';

        when "001" =>
          nibble <= debug_ir(7 downto 4);
          AN(1) <= '0';

        when "010" =>
          nibble <= debug_pc(3 downto 0);
          AN(2) <= '0';

        when "011" =>
          nibble <= debug_pc(7 downto 4);
          AN(3) <= '0';

        when "100" =>
          nibble <= debug_d(3 downto 0);
          AN(4) <= '0';

        when "101" =>
          nibble <= debug_d(7 downto 4);
          AN(5) <= '0';

        when "110" =>
          nibble <= debug_a(3 downto 0);
          AN(6) <= '0';

        when others =>
          nibble <= debug_a(7 downto 4);
          AN(7) <= '0';

      end case;

    end if;

  end process;


  ---------------------------------------------------------------------------
  -- HEX -> 7 segmentos
  ---------------------------------------------------------------------------

  process(nibble)
  begin

    case nibble is
      when x"0" => seg <= "1000000";
      when x"1" => seg <= "1111001";
      when x"2" => seg <= "0100100";
      when x"3" => seg <= "0110000";
      when x"4" => seg <= "0011001";
      when x"5" => seg <= "0010010";
      when x"6" => seg <= "0000010";
      when x"7" => seg <= "1111000";
      when x"8" => seg <= "0000000";
      when x"9" => seg <= "0010000";
      when x"A" => seg <= "0001000";
      when x"B" => seg <= "0000011";
      when x"C" => seg <= "1000110";
      when x"D" => seg <= "0100001";
      when x"E" => seg <= "0000110";
      when x"F" => seg <= "0001110";
      when others => seg <= "1111111";
    end case;

  end process;

  CA <= seg(0);
  CB <= seg(1);
  CC <= seg(2);
  CD <= seg(3);
  CE <= seg(4);
  CF <= seg(5);
  CG <= seg(6);

  DP <= '1';

end architecture;
