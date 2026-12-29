# frozen_string_literal: true

require 'test_helper'

class MachineTest < ActiveSupport::TestCase
  def setup
    super
    @user = users(:ironman)
    @machine = @user.machines.first
  end

  test 'machine is valid' do
    assert_predicate @machine, :valid?
  end

  test "name can't be nil" do
    @machine.name = nil
    assert_not_predicate @machine, :valid?
  end

  test "name can't be empty" do
    @machine.name = '    '
    assert_not_predicate @machine, :valid?
  end

  test "mac can't be nil" do
    @machine.mac = nil
    assert_not_predicate @machine, :valid?
  end

  test "mac can't be empty" do
    @machine.mac = '     '
    assert_not_predicate @machine, :valid?
  end

  test 'mac should be unique' do
    duplicate_machine = @machine.dup
    @machine.save
    assert_not_predicate duplicate_machine, :valid?
  end

  test 'mac must be of a valid format' do
    valid_macs = ['AD:14:D4:87:4B:D7', 'ba:d4:8a:54:47:3f', '23:Eb:1a:3A:BC:f7', 'AD-14-D4-87-4B-D7',
                  'ba-d4-8a-54-47-3f', 'AD14D4874BD7', 'bad48a54473f', 'AD14.D487.4BD7',
                  'ad14.d487.4bd7', 'AD14.d487.4bD7']

    invalid_macs = ['AD:14', # must not be too short
                    'AD:14:D4:87:4B:', # trailing colon
                    'AD:14:D4:87:4B:45:DE', # must not be too long
                    'AG:14:D4:87:4B:D7', # must be hexadecimal
                    'AD/14/D4/87/4B/D7',
                    'AD:143:D4:87:4B:D', # must be 6 times XX
                    'AD:14-D4:87:4B:D7', # must follow one format
                    'AD:14D4:87:4B:D7',
                    'AD14.D487.',
                    'AD14.D487.4BD',
                    'AD14.D487.4BD78',
                    'AD14XD487X4BD7']
    valid_macs.each do |valid_mac|
      @machine.mac = valid_mac
      assert_predicate @machine, :valid?, "#{valid_mac.inspect} should be valid"
    end

    invalid_macs.each do |invalid_mac|
      @machine.mac = invalid_mac
      assert_not_predicate @machine, :valid?, "#{invalid_mac.inspect} should be invalid"
    end
  end

  test 'mac should be normalized' do
    ['AD:14:D4:87:4B:D7', 'AD-14-D4-87-4B-D7', 'AD14D4874BD7', 'AD14.D487.4BD7'].each do |mac|
      @machine.mac = mac
      assert_equal 'ad:14:d4:87:4b:d7', @machine.mac
    end
  end

  test 'machines should be destroyed when the user is destroyed' do
    @machine.save
    assert_difference 'Machine.count', -1 do
      @user.destroy
    end
  end

  test "ip can't be nil" do
    @machine.ip = nil
    assert_not_predicate @machine, :valid?
  end

  test 'machine should have an ip assigned after creation' do
    machine = Machine.new(name: 'Will have an ip', mac: '42:42:42:42:42:42', user: @user)
    assert machine.save
    assert_not_nil machine.ip
  end

  test 'should raise an error if no more ips available' do
    machine = Machine.new(name: 'Will not have an ip', mac: '42:42:42:42:42:42', user: @user)
    Ip.destroy_all
    assert_nil Ip.find_by(machine_id: nil)
    assert_not_predicate machine, :valid?
    assert_equal ['No more IPs available'], machine.errors.full_messages
  end

  test "machine shouldn't be assigned a new ip if it already has one" do
    machine = Machine.new(name: 'Will have an ip', mac: '42:42:42:42:42:42', user: @user)
    machine.save
    assert_not_nil machine.ip
    ip = machine.ip
    machine.save
    assert_equal ip, machine.ip
  end

  test 'ip should be free when machine is destroyed' do
    ip = @machine.ip
    assert_not_nil ip.machine_id
    @machine.destroy
    assert_nil ip.machine_id
  end

  test 'with_internet_access selects the machines whose owner has internet access' do
    expected = Machine.all.to_a.select { |machine| machine.user.internet_access? }.map(&:id).sort

    assert_equal expected, Machine.with_internet_access.pluck(:id).sort
  end

  test 'with_internet_access follows the owner losing access' do
    machine = machines(:ultron)
    assert_includes Machine.with_internet_access, machine

    subscriptions(:subscription3).update!(cancelled_at: Time.current)

    assert_not_includes Machine.with_internet_access, machine
  end
end
