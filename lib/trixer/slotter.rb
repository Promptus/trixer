require "trixer/combinator"

module Trixer
  class Slotter

    Booking = Struct.new(:id, :slot, :duration, :amount, :places, keyword_init: true)
    Place = Struct.new(:id, :capacity, :priority, :bookings, keyword_init: true)

    # for example [64..88] => 16:00 - 22:00
    attr_reader :slots
    attr_reader :blocked_slots
    attr_reader :gap_slots
    attr_reader :limit

    attr_reader :slot_limit
    attr_reader :total

    # maximum capacity per slot
    attr_reader :total_slotcapacity

    attr_reader :total_capacity
    attr_reader :booked_capacity
    attr_reader :max_capacity

    # occupied places per slot
    # slot => [t1, t3]
    attr_reader :occupied_places_index

    attr_reader :free_capacity_index

    attr_reader :amount_index

    attr_reader :booked_slots_index

    # returns all bookings as internal structs for the given date
    attr_reader :booking_index

    # returns all open places as internal structs for the given date
    # they should be sorted by capacity and number
    attr_reader :place_index
    attr_reader :links

    def initialize(slots:, places:, links:, limit: nil, slot_limit: nil, blocked_slots: [])
      @slots = slots
      @blocked_slots = Set.new(blocked_slots)
      @gap_slots = {}
      slots.each_with_index { |slot, idx| @gap_slots[slot] = true if slots[idx-1] != slot-1 }

      @limit = limit
      @slot_limit = slot_limit
      # fill missing links with empty array
      @links = places.inject(links || {}) { |h,place| h[place.id] ? h : h.merge(place.id => []) }
      @total_slotcapacity ||= places.sum(&:capacity)
      @total_capacity = @total_slotcapacity * @slots.size
      @place_index = places.sort { |x, y| x.capacity <=> y.capacity }.inject({}) { |h, place| h.merge(place.id => place) }
      @occupied_places_index = slots.inject({}) { |h, slot| h.merge(slot => Set.new) }
      @amount_index = slots.inject({}) { |h, slot| h.merge(slot => 0) }
      @free_capacity_index = slots.inject({}) { |h, slot| h.merge(slot => total_slotcapacity) }
      @booked_slots_index = @place_index.keys.inject({}) { |h, place_id| h.merge(place_id => {}) }
      @max_capacity = capacity_index.keys.max.to_i
      @booking_index = {}
      @total = 0
      @booked_capacity = 0
    end

    def slot_blocked?(slot)
      @blocked_slots.include?(slot)
    end

    def slot_bookable?(slot:, duration:)
      return false if slot_blocked?(slot)

      booking_slots = (slot..slot+duration-1).to_a
      return false if (slots & booking_slots).size != duration

      true
    end

    def linksize_index
      @linksize_index ||= begin
        @linksize_index = {}
        links.each do |place_id, lnks|
          @linksize_index[place_id] ||=0
          @linksize_index[place_id] += lnks.size
          lnks.each do |linked_id|
            @linksize_index[linked_id] ||= 0
            @linksize_index[linked_id] += 1
          end
        end
        @linksize_index
      end
    end

    # this index holds all combinations for each capacity
    # hash: capacity => [[t1], [t2], [t1, t2]]
    def capacity_index
      return @capacity_index if @capacity_index

      @capacity_index = {}
      place_index.values.each do |place|
        @capacity_index[place.capacity] ||= []
        @capacity_index[place.capacity] << Set.new([place.id])
      end
      Trixer::Combinator.combinations(adjacency_list: links, objects: place_index.values.map(&:id)).each do |comb|
        comb_capacity = comb.inject(0) { |sum, place_id| sum += place_index[place_id].capacity }
        @capacity_index[comb_capacity] ||= []
        @capacity_index[comb_capacity] << Set.new(comb)
      end
      place_ids = place_index.keys
      positions = place_ids.each_with_index.to_h
      buckets = @capacity_index.values.map do |combinations|
        combinations.map { |combination| combination.map { |id| positions.fetch(id) } }
      end
      weights = Native.run("group_weights", buckets: buckets, links: place_ids.map { |id| linksize_index[id] || 0 })
      @capacity_index.keys.zip(weights).each do |capacity, group_weights|
        ranked = @capacity_index.fetch(capacity).zip(group_weights)
        ranked.sort! do |(first, first_weight), (second, second_weight)|
          order = first_weight <=> second_weight
          next order unless order.zero?

          first_priority = first.map { |id| place_index[id].priority || 100_000 }.min
          second_priority = second.map { |id| place_index[id].priority || 100_000 }.min
          first_priority <=> second_priority
        end
        @capacity_index[capacity] = ranked.map(&:first)
      end
      # make sure the capacity index keys are sorted correctly
      @capacity_index = @capacity_index.sort.to_h
    end

    def max_capacity_for(place_id:)
      capacity_index.reverse_each do |cap, combs|
        return cap if combs.any? { |comb| comb.include?(place_id) }
      end
      place_index[place_id].capacity
    end

    def occupied_places_for(booking_slots:)
      occupied_places_index.values_at(*booking_slots).inject(Set.new) { |s,op| s | op }
    end

    def booking_slots(booking:, check_blocked: true)
      slot = booking.slot
      return [] if !slot.is_a?(Integer)
      return [] if check_blocked && slot_blocked?(slot)

      (slot..slot+booking.duration-1).to_a
    end

    # check_blocked: blocked slots only restrict where a new booking may start.
    # Pass false for bookings that already exist, so they occupy their slots
    # even if they start on a blocked slot.
    def add_booking(booking:, place_restriction: nil, dry_run: false, check_limits: true, check_blocked: true)
      return :invalid_capacity if !booking.amount.is_a?(Integer) || booking.amount > max_capacity

      booking_slots = booking_slots(booking: booking, check_blocked: check_blocked)
      error = booking_error(slot: booking.slot, amount: booking.amount, duration: booking.duration,
                            booking_slots: booking_slots, check_limits: check_limits)
      return error if error

      assignment = assignments_for(amount: booking.amount, windows: [booking_slots],
                                   place_restriction: place_restriction, result_limit: 1).first
      return :no_combination_found unless assignment
      return true if dry_run

      combination = assignment.last
      booking_slots.each do |slot|
        @occupied_places_index[slot] = @occupied_places_index[slot] + combination
        @free_capacity_index[slot] = total_slotcapacity - occupied_places_index[slot].sum { |id| place_index[id].capacity }
        raise "free capacity is negative (#{@free_capacity_index[slot]}) at slot #{slot}" if @free_capacity_index[slot] < 0
      end
      booking.places = combination
      combination.each do |place_id|
        @place_index[place_id].bookings ||= []
        @place_index[place_id].bookings << booking
        booking_slots.each do |slot|
          @booked_slots_index[place_id][slot] = booking
        end
      end
      @amount_index[booking.slot] += booking.amount
      @booking_index[booking.id] = booking
      @booked_capacity += booking.duration * booking.amount
      @total += booking.amount
      @place_slot_data_index = nil
      true
    end

    def open_slots(around_slot:, amount:, duration:, result_limit: nil, check_limits: true, place_restriction: nil)
      return [] if amount > max_capacity
      return [] if check_limits && slot_limit && amount > slot_limit
      return [] if check_limits && limit && amount > limit
      return [] unless amount.is_a?(Integer)

      ordered_slots = slots.sort { |x, y| (around_slot - x).abs <=> (around_slot - y).abs }
      ordered_slots = ordered_slots.take(1) if result_limit && 0 >= result_limit
      starts = []
      windows = []
      ordered_slots.each do |slot|
        covered = booking_slots(booking: Booking.new(slot: slot, duration: duration))
        next if booking_error(slot: slot, amount: amount, duration: duration,
                              booking_slots: covered, check_limits: check_limits)

        starts << slot
        windows << covered
      end
      # Use Ruby's comparison to handle fractional and arbitrarily large limits.
      count = result_limit && (1..windows.size).bsearch { |size| size >= result_limit }
      assignments_for(amount: amount, windows: windows, place_restriction: place_restriction,
                      result_limit: count).map { |window, _| starts[window] }
    end

    def booked_ratio
      return 0.0 if total_capacity.zero?
      booked_capacity/total_capacity.to_f
    end

    def slot_distances
      @slot_distances = {}
      @place_index.each do |place_id, place|
        @slot_distances[place_id] = slots.reverse.each_with_index
      end
    end

    def free_amount_at(slot:)
      slot_free = slot_limit ? [0, slot_limit - amount_index[slot]].max : 999_999
      total_free = limit ? [0, limit - total].max : 999_999
      [total_free, slot_free, free_capacity_index[slot]].min
    end

    private

    def booking_error(slot:, amount:, duration:, booking_slots:, check_limits:)
      return :slot_unavailable if (slots & booking_slots).size != duration
      return :total_limit_reached if check_limits && limit && total + amount > limit
      return :slot_limit_reached if check_limits && slot_limit && amount_index[slot] + amount > slot_limit
      return :out_of_capacity if booking_slots.any? { |covered_slot| free_capacity_index[covered_slot] < amount }
    end

    def assignments_for(amount:, windows:, place_restriction:, result_limit:)
      return [] if windows.empty?

      combinations = capacity_index.flat_map { |capacity, groups| capacity < amount ? [] : groups }
      return [] if combinations.empty?

      # Dense indices let Go compare membership while Ruby retains the original
      # IDs and combination objects used by the public booking indexes.
      places = Hash.new { |ids, id| ids[id] = ids.size }
      slot_numbers = Hash.new { |numbers, slot| numbers[slot] = numbers.size }
      indexed_windows = windows.map { |window| window.map { |slot| slot_numbers[slot] } }
      occupied = slot_numbers.keys.map do |slot|
        occupied_places_index.fetch(slot).select { |id| id }.map { |id| places[id] }
      end
      restricted = !!(place_restriction && place_restriction.any?)
      allowed = restricted ? place_restriction.map { |id| places[id] } : []
      candidates = combinations.map { |combination| combination.map { |id| places[id] } }

      Native.run("assign", combinations: candidates, occupied: occupied, windows: indexed_windows,
                 restricted: restricted, allowed: allowed, limit: result_limit || 0).map do |window, choice|
        [window, combinations[choice]]
      end
    end
  end
end
