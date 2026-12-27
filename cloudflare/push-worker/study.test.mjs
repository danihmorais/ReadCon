import {test} from 'node:test'
import assert from 'node:assert/strict'
import {dispatchStudy,nextSlot,parseStudy,studyMessage} from './study.mjs'

const plan = {start:540,end:1080,interval:45,days:'12345',zone:'America/Sao_Paulo',
  pause:0,goal:false,cards:false,completed:'',review:-1,version:'b'.repeat(32)}
const utc = value => Date.parse(value+'Z')/1000
const slot = (time,options={}) => new Date(1000*nextSlot({...plan,...options},utc(time))).toISOString().slice(0,16)

test('hora local, intervalo, fim inclusivo, fim de semana, pausa e horário único', () => {
  assert.equal(slot('2026-12-21T11:59'),'2026-12-21T12:00')
  assert.equal(slot('2026-12-21T12:00'),'2026-12-21T12:45')
  assert.equal(slot('2026-12-21T20:59'),'2026-12-21T21:00')
  assert.equal(slot('2026-12-25T21:00'),'2026-12-28T12:00')
  assert.equal(slot('2026-12-21T12:00',{interval:0}),'2026-12-22T12:00')
  assert.equal(slot('2026-12-21T12:00',{pause:utc('2026-12-21T13:31')}),'2026-12-21T14:15')
  assert.equal(slot('2026-12-21T12:00',{pause:utc('2026-12-21T13:30')}),'2026-12-21T13:30')
})

test('mudança de fuso e horário de verão sem repetir hora ambígua', () => {
  const us = {zone:'America/New_York',days:'7',interval:0}
  assert.equal(slot('2026-03-07T15:00',us),'2026-03-08T13:00')
  assert.equal(slot('2026-03-08T05:00',{...us,start:150}),'2026-03-15T06:30')
  assert.equal(slot('2026-11-01T05:30',{...us,start:90}),'2026-11-08T06:30')
  assert.equal(slot('2026-12-21T00:00',{zone:'Asia/Kathmandu'}),'2026-12-21T03:15')
})

test('recusa horários, intervalos e fusos inválidos e descarta progresso sem adesão', () => {
  for (const change of [{start:-1},{end:1450},{interval:1},{interval:541},{days:''},
      {zone:'Bad/Zone'},{pause:99999999999},{cards:1},{review:-2}]) {
    assert.equal(parseStudy({...plan,...change},0),null)
  }
  assert.deepEqual(parseStudy({...plan,review:1,completed:'2026-12-21'},0),plan)
})

test('condições da meta e dos cartões dependem da data local e da próxima revisão', () => {
  const at = utc('2026-12-22T01:30')
  const prefs = {...plan,goal:true,cards:true,completed:'2026-12-21',review:at+1}
  assert.equal(studyMessage(prefs,at),'')
  assert.match(studyMessage(prefs,at+1),/flashcards/)
  assert.match(studyMessage(prefs,at+86400),/meta/)
  assert.equal(studyMessage({...plan,cards:true},at),'')
  assert.match(studyMessage(plan,at),/estudar/)
})

test('study alerts honor English and keep Portuguese for existing schedules', () => {
  const at = utc('2026-12-21T12:00')
  const english = parseStudy({...plan, language:'en'},at)
  assert.match(studyMessage(english,at),/Time to study/)
  assert.match(studyMessage({...english,goal:true},at),/reading/)
  assert.match(studyMessage({...english,cards:true,review:0},at),/review/)
  assert.match(studyMessage({...english,cards:true,review:0,goal:true},at),/reading goal/)
  assert.match(studyMessage(parseStudy(plan,at),at),/Hora de estudar/)
})

test('only transient failures and unsent reminders return to the queue', async () => {
  const at = utc('2026-12-21T12:00')
  const results = Array.from({length:6},(_,fid) => ({
    fid, next_due:at, revision:7, settings:JSON.stringify(plan)
  }))
  const batches = []
  const DB = {
    prepare: () => ({bind: (...args) => ({args, all:async () => ({results})})}),
    batch: async statements => {
      batches.push(statements.map(s => s.args))
      return statements.map(() => ({meta:{changes:1}}))
    }
  }
  await assert.rejects(dispatchStudy({DB,FCM_SERVICE_ACCOUNT:true},at,async ({row}) => {
    if (row.fid === 1) throw Error('offline')
    return row.fid === 2 ? 'pause' : 'accepted'
  }), /FCM/)
  assert.deepEqual(batches[1],[1,2,4,5].map(id => [at,id,at+2700,7]))
})

test('a skipped weekly slot still schedules the following week', () => {
  assert.equal(slot('2026-03-02T12:00', {
    zone:'America/New_York', days:'7', start:150, interval:0
  }), '2026-03-15T06:30')
})

test('valid fixed-offset device time zones are accepted', () => {
  const fixed = parseStudy({...plan,zone:'Etc/GMT+3'},0)
  assert.equal(fixed?.zone, 'Etc/GMT+3')
  assert.equal(slot('2026-12-21T11:59',fixed), '2026-12-21T12:00')
})
