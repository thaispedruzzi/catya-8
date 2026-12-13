library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity catya8_core is
  port (
    clk            : in  std_logic;
    program_mode   : in  std_logic;
    prog_we        : in  std_logic;
    prog_addr      : in  std_logic_vector(7 downto 0);
    prog_data      : in  std_logic_vector(7 downto 0);
    prog_view_addr : in  std_logic_vector(7 downto 0);
    prog_view_data : out std_logic_vector(7 downto 0);
    cpu_reset      : in  std_logic;
    cpu_enable     : in  std_logic;
    switch_in      : in  std_logic_vector(15 downto 0);
    display_out    : out std_logic_vector(15 downto 0);
    led_out        : out std_logic_vector(13 downto 0);
    debug_a        : out std_logic_vector(7 downto 0);
    debug_d        : out std_logic_vector(7 downto 0);
    debug_pc       : out std_logic_vector(7 downto 0);
    debug_ir       : out std_logic_vector(7 downto 0);
    debug_z        : out std_logic
  );
end entity;

architecture rtl of catya8_core is
  subtype byte_t is std_logic_vector(7 downto 0);
  type program_mem_t is array (0 to 255) of byte_t;
  type data_mem_t    is array (0 to 255) of byte_t;

  signal program_mem : program_mem_t := (others => x"00");
  signal data_mem    : data_mem_t    := (others => x"00");

  signal reg_a : byte_t := x"00";
  signal reg_d : byte_t := x"00";
  signal pc    : unsigned(7 downto 0) := (others => '0');
  signal flag_z : std_logic := '0';

  signal display_lo_reg : byte_t := x"00";
  signal display_hi_reg : byte_t := x"00";

  signal led_lo_reg : byte_t := x"00";
  signal led_hi_reg : byte_t := x"00";

  constant SWITCH_LO_ADDR : byte_t := x"C2";
  constant SWITCH_HI_ADDR : byte_t := x"C3";
  constant DISP_LO_ADDR   : byte_t := x"D0";
  constant DISP_HI_ADDR   : byte_t := x"D1";
  constant LED_LO_ADDR    : byte_t := x"D2";
  constant LED_HI_ADDR    : byte_t := x"D3";

  function read_data(
    addr : byte_t;
    ram : data_mem_t;
    switches : std_logic_vector(15 downto 0);
    disp_lo : byte_t;
    disp_hi : byte_t;
    led_lo  : byte_t;
    led_hi  : byte_t
  ) return byte_t is
  begin
    if addr = SWITCH_LO_ADDR then
      return switches(7 downto 0);
    elsif addr = SWITCH_HI_ADDR then
      return switches(15 downto 8);
    elsif addr = DISP_LO_ADDR then
      return disp_lo;
    elsif addr = DISP_HI_ADDR then
      return disp_hi;
    elsif addr = LED_LO_ADDR then
      return led_lo;
    elsif addr = LED_HI_ADDR then
      return "00" & led_hi(5 downto 0);
    else
      return ram(to_integer(unsigned(addr)));
    end if;
  end function;

begin
  prog_view_data <= program_mem(to_integer(unsigned(prog_view_addr)));
  debug_ir <= program_mem(to_integer(pc));

  process(clk)
    variable instr, operand, x_value, alu_result : byte_t;
    variable xsel : std_logic;
    variable dest : std_logic_vector(1 downto 0);
    variable comp : std_logic_vector(3 downto 0);
    variable canonical, update_z : boolean;
  begin
    if rising_edge(clk) then
      if program_mode = '1' then
        pc <= (others => '0');
        if prog_we = '1' then
          program_mem(to_integer(unsigned(prog_addr))) <= prog_data;
        end if;

      elsif cpu_reset = '1' then
        reg_a <= x"00";
        reg_d <= x"00";
        pc <= (others => '0');
        flag_z <= '0';
        display_lo_reg <= x"00";
        display_hi_reg <= x"00";
        led_lo_reg <= x"00";
        led_hi_reg <= x"00";

      elsif cpu_enable = '1' then
        instr := program_mem(to_integer(pc));

        if instr = x"00" then
          pc <= pc + 1;

        elsif instr = x"01" then
          pc <= pc;

        elsif instr = x"10" then
          operand := program_mem(to_integer(pc + 1));
          reg_a <= operand;
          pc <= pc + 2;

        elsif instr = x"20" then
          pc <= unsigned(reg_a);

        elsif instr = x"21" then
          if flag_z = '1' then pc <= unsigned(reg_a);
          else pc <= pc + 1;
          end if;

        elsif instr = x"22" then
          if flag_z = '0' then pc <= unsigned(reg_a);
          else pc <= pc + 1;
          end if;

        elsif instr(7) = '1' then
          xsel := instr(6);
          dest := instr(5 downto 4);
          comp := instr(3 downto 0);

          if xsel = '0' then
            x_value := reg_a;
          else
            x_value := read_data(
              reg_a, data_mem, switch_in,
              display_lo_reg, display_hi_reg,
              led_lo_reg, led_hi_reg
            );
          end if;

          case comp is
            when x"0" => alu_result := x_value;
            when x"1" => alu_result := reg_d;
            when x"2" => alu_result := std_logic_vector(unsigned(reg_d) + unsigned(x_value));
            when x"3" => alu_result := std_logic_vector(unsigned(reg_d) - unsigned(x_value));
            when x"4" => alu_result := std_logic_vector(unsigned(x_value) - unsigned(reg_d));
            when x"5" => alu_result := reg_d and x_value;
            when x"6" => alu_result := reg_d or x_value;
            when x"7" => alu_result := reg_d xor x_value;
            when x"8" => alu_result := std_logic_vector(unsigned(reg_d) + 1);
            when x"9" => alu_result := std_logic_vector(unsigned(reg_d) - 1);
            when x"A" => alu_result := std_logic_vector(unsigned(x_value) + 1);
            when x"B" => alu_result := std_logic_vector(unsigned(x_value) - 1);
            when x"C" => alu_result := x"00";
            when x"D" => alu_result := x"01";
            when x"E" => alu_result := not reg_d;
            when x"F" => alu_result := not x_value;
            when others => alu_result := x"00";
          end case;

          canonical := false;
          update_z := false;

          case instr is
            when x"80" | x"C0" | x"91" | x"A1" =>
              canonical := true;
            when x"82" | x"C2" | x"83" | x"C3" |
                 x"85" | x"C5" | x"86" | x"C6" |
                 x"87" | x"C7" | x"88" | x"89" |
                 x"8C" | x"8E" | x"B3" | x"F3" =>
              canonical := true;
              update_z := true;
            when others =>
              null;
          end case;

          if canonical then
            case dest is
              when "00" =>
                reg_d <= alu_result;
              when "01" =>
                reg_a <= alu_result;
              when "10" =>
                if reg_a = DISP_LO_ADDR then
                  display_lo_reg <= alu_result;
                elsif reg_a = DISP_HI_ADDR then
                  display_hi_reg <= alu_result;
                elsif reg_a = LED_LO_ADDR then
                  led_lo_reg <= alu_result;
                elsif reg_a = LED_HI_ADDR then
                  led_hi_reg <= "00" & alu_result(5 downto 0);
                elsif reg_a = SWITCH_LO_ADDR or reg_a = SWITCH_HI_ADDR then
                  null;
                else
                  data_mem(to_integer(unsigned(reg_a))) <= alu_result;
                end if;
              when others =>
                null;
            end case;

            if update_z then
              if alu_result = x"00" then flag_z <= '1';
              else flag_z <= '0';
              end if;
            end if;
          end if;

          pc <= pc + 1;

        else
          pc <= pc + 1;
        end if;
      end if;
    end if;
  end process;

  display_out <= display_hi_reg & display_lo_reg;
  led_out <= led_hi_reg(5 downto 0) & led_lo_reg;
  debug_a  <= reg_a;
  debug_d  <= reg_d;
  debug_pc <= std_logic_vector(pc);
  debug_z  <= flag_z;
end architecture;
