import {test} from 'node:test';import assert from 'node:assert/strict';import {localDay,addDays,dayNumber,activeHabit,dayStatus} from '../lib/dates.mjs';
test('75 días inclusivos',()=>{assert.equal(addDays('2027-01-01',74),'2027-03-16');assert.equal(dayNumber('2027-01-01','2027-03-16'),75)});
test('fecha local Bogotá',()=>assert.equal(localDay('America/Bogota',new Date('2027-01-02T02:00:00Z')),'2027-01-01'));
test('hábito posterior y descanso',()=>{let h={id:'a',active_from:'2027-01-10'};assert.equal(activeHabit(h,'2027-01-09'),false);assert.equal(dayStatus([h],[{habit_id:'a',day:'2027-01-10',status:'rest'}],'2027-01-10'),'rest')});
