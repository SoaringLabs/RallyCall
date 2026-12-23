import I18N from './i18n.js';

const HORN_SRC = "/assets/rally-horn.png";

const ROLE_MEDALLION = {
  tank: `<svg class="role-medallion" viewBox="0 0 24 24" aria-hidden="true">
    <circle cx="12" cy="12" r="11" fill="#0B0907"/>
    <circle cx="12" cy="12" r="10.2" fill="url(#bronze-ring)"/>
    <circle cx="12" cy="12" r="8.4" fill="url(#enamel-tank)" stroke="#111A2B" stroke-width="0.6"/>
    <path d="M12 5.4L6.8 7.5v4.3c0 3.4 2.2 6.2 5.2 7.2 3-1 5.2-3.8 5.2-7.2V7.5L12 5.4z" fill="url(#shield-lo)" stroke="#13294B" stroke-width="0.8"/>
    <path d="M12 5.4L6.8 7.5v4.3c0 3.4 2.2 6.2 5.2 7.2V5.4z" fill="url(#shield-hi)"/>
    <path d="M12 6.5v11.4" stroke="rgba(255,255,255,0.65)" stroke-width="0.7"/>
  </svg>`,
  heal: `<svg class="role-medallion" viewBox="0 0 24 24" aria-hidden="true">
    <circle cx="12" cy="12" r="11" fill="#0B0907"/>
    <circle cx="12" cy="12" r="10.2" fill="url(#bronze-ring)"/>
    <circle cx="12" cy="12" r="8.4" fill="url(#enamel-heal)" stroke="#092916" stroke-width="0.6"/>
    <path d="M10.2 6.3h3.6v3.9h3.9v3.6h-3.9v3.9h-3.6v-3.9H6.3v-3.6h3.9V6.3z" fill="#0B3B1E" transform="translate(0.5,0.7)"/>
    <path d="M10.2 6.3h3.6v3.9h3.9v3.6h-3.9v3.9h-3.6v-3.9H6.3v-3.6h3.9V6.3z" fill="#F2FFF7" stroke="#6CE098" stroke-width="0.75"/>
    <rect x="10.9" y="7.1" width="1.2" height="9.8" fill="#FFFFFF" opacity="0.75"/>
  </svg>`,
  dps: `<svg class="role-medallion" viewBox="0 0 24 24" aria-hidden="true">
    <circle cx="12" cy="12" r="11" fill="#0B0907"/>
    <circle cx="12" cy="12" r="10.2" fill="url(#bronze-ring)"/>
    <circle cx="12" cy="12" r="8.4" fill="url(#enamel-dps)" stroke="#330908" stroke-width="0.6"/>
    <path d="M17.3 6.7L15.8 10.6L11.1 15.3L8.7 12.9L13.4 8.2L17.3 6.7Z" fill="url(#blade-steel)" stroke="#2A0E0D" stroke-width="0.7" stroke-linejoin="round"/>
    <path d="M16.9 7.1L10.3 13.7" stroke="#FFFFFF" stroke-width="0.85" stroke-linecap="round"/>
    <path d="M7.6 11.4L12.6 16.4" stroke="#E8BE6E" stroke-width="1.9" stroke-linecap="round"/>
    <path d="M9.6 14.4L7.1 16.9" stroke="#C49343" stroke-width="2.1" stroke-linecap="round"/>
    <circle cx="6.7" cy="17.3" r="1.2" fill="#F0CD82"/>
  </svg>`
};

const CLASS_ICON = {
  priest: `<svg class="class-badge" viewBox="0 0 20 20" aria-hidden="true"><circle cx="10" cy="10" r="9" fill="#23201C" stroke="#B7AEA0" stroke-width="1"/><path d="M10 4v12M6.5 7.5h7" stroke="#FFFFFF" stroke-width="1.8" stroke-linecap="round"/><circle cx="10" cy="7.5" r="2.2" fill="none" stroke="#E9D6A5" stroke-width="1"/></svg>`,
  warrior: `<svg class="class-badge" viewBox="0 0 20 20" aria-hidden="true"><circle cx="10" cy="10" r="9" fill="#281F17" stroke="#C79C6E" stroke-width="1"/><path d="M14.5 5.5L7.5 12.5M6.5 11.2l2.3 2.3M5.5 14.5l1.6-1.6" stroke="#E6C39A" stroke-width="1.7" stroke-linecap="round"/></svg>`,
  mage: `<svg class="class-badge" viewBox="0 0 20 20" aria-hidden="true"><circle cx="10" cy="10" r="9" fill="#132531" stroke="#69CCF0" stroke-width="1"/><path d="M10 4.2l1.8 4 4 1.8-4 1.8-1.8 4-1.8-4-4-1.8 4-1.8z" fill="#8EDDF9"/></svg>`,
  druid: `<svg class="class-badge" viewBox="0 0 20 20" aria-hidden="true"><circle cx="10" cy="10" r="9" fill="#2A1A0D" stroke="#FF7D0A" stroke-width="1"/><path d="M6.2 13.8C6.5 8.5 9.8 5.8 14.5 5.5c-.3 4.8-3 8.1-8.3 8.3z" fill="#FF9B40"/><path d="M6.5 13.5L12.5 7.5" stroke="#3D1F08" stroke-width="1.1" stroke-linecap="round"/></svg>`,
  rogue: `<svg class="class-badge" viewBox="0 0 20 20" aria-hidden="true"><circle cx="10" cy="10" r="9" fill="#262413" stroke="#FFF569" stroke-width="1"/><path d="M6 14l8-8M14 14L6 6" stroke="#FFF47A" stroke-width="1.6" stroke-linecap="round"/></svg>`,
  hunter: `<svg class="class-badge" viewBox="0 0 20 20" aria-hidden="true"><circle cx="10" cy="10" r="9" fill="#1B2415" stroke="#ABD473" stroke-width="1"/><path d="M6.5 13.5c0-4.2 3-7 7-7M6.5 13.5l7-7M11 6.5h2.5V9" fill="none" stroke="#C5E896" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/></svg>`,
  warlock: `<svg class="class-badge" viewBox="0 0 20 20" aria-hidden="true"><circle cx="10" cy="10" r="9" fill="#1E182B" stroke="#9482C9" stroke-width="1"/><path d="M10 4.5l4 5.5-4 5.5-4-5.5z" fill="none" stroke="#B7A7E8" stroke-width="1.5" stroke-linejoin="round"/><circle cx="10" cy="10" r="1.5" fill="#D5C8FF"/></svg>`,
  shaman: `<svg class="class-badge" viewBox="0 0 20 20" aria-hidden="true"><circle cx="10" cy="10" r="9" fill="#101E2E" stroke="#3E9BFF" stroke-width="1"/><path d="M11.2 4.5L6.8 10.5h3.4l-1.4 5 4.6-6.2h-3.3z" fill="#6BB6FF"/></svg>`,
  paladin: `<svg class="class-badge" viewBox="0 0 20 20" aria-hidden="true"><circle cx="10" cy="10" r="9" fill="#2B1822" stroke="#F58CBA" stroke-width="1"/><path d="M7.5 6.5h5v3.2h-5zM10 9.7v4.8" fill="none" stroke="#F9B3D1" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/></svg>`
};

const STAGE_GROUPS = {
  en: [
    {
      id: 'dm-n',
      activity: 'Dire Maul North',
      size: 4,
      max: 5,
      leader: 'Aldric',
      color: '#C79C6E',
      t: 1,
      h: 0,
      d: 3,
      needs: ['heal'],
      note: 'Tribute run, king buffs up — LF1M Healer, ready at entrance',
      draft: '60 Holy Priest, ready to head into Dire Maul North!',
      members: [
        { name: 'Aldric', clsKey: 'warrior', cls: 'Warrior', color: '#C79C6E', role: 'tank', lvl: 60, leader: true },
        { name: 'Sable', clsKey: 'hunter', cls: 'Hunter', color: '#ABD473', role: 'dps', lvl: 60 },
        { name: 'Kaelen', clsKey: 'mage', cls: 'Mage', color: '#69CCF0', role: 'dps', lvl: 60 },
        { name: 'Maren', clsKey: 'rogue', cls: 'Rogue', color: '#FFF569', role: 'dps', lvl: 59 }
      ]
    },
    {
      id: 'lbrs',
      activity: 'Lower Blackrock Spire',
      size: 4,
      max: 5,
      leader: 'Vaelia',
      color: '#FFFFFF',
      t: 0,
      h: 1,
      d: 3,
      needs: ['tank'],
      note: 'Full gem + UBRS key run, LF Tank — summon ready at door',
      draft: '60 Prot Warrior, have keys & ready to tank LBRS.',
      members: [
        { name: 'Vaelia', clsKey: 'priest', cls: 'Priest', color: '#FFFFFF', role: 'heal', lvl: 60, leader: true },
        { name: 'Dorian', clsKey: 'warlock', cls: 'Warlock', color: '#9482C9', role: 'dps', lvl: 60 },
        { name: 'Tamsin', clsKey: 'mage', cls: 'Mage', color: '#69CCF0', role: 'dps', lvl: 60 },
        { name: 'Rowan', clsKey: 'hunter', cls: 'Hunter', color: '#ABD473', role: 'dps', lvl: 58 }
      ]
    },
    {
      id: 'dm-e',
      activity: 'Dire Maul East',
      size: 4,
      max: 5,
      leader: 'Bramwell',
      color: '#FF7D0A',
      t: 1,
      h: 1,
      d: 2,
      needs: ['dps'],
      note: 'Jump runs + rich thorium, LF1M ranged DPS, quick clears',
      draft: '60 Frost Mage with water & ports, down for DM East!',
      members: [
        { name: 'Bramwell', clsKey: 'druid', cls: 'Druid', color: '#FF7D0A', role: 'tank', lvl: 60, leader: true },
        { name: 'Celeste', clsKey: 'paladin', cls: 'Paladin', color: '#F58CBA', role: 'heal', lvl: 60 },
        { name: 'Orin', clsKey: 'warlock', cls: 'Warlock', color: '#9482C9', role: 'dps', lvl: 60 },
        { name: 'Faye', clsKey: 'mage', cls: 'Mage', color: '#69CCF0', role: 'dps', lvl: 59 }
      ]
    },
    {
      id: 'strat-l',
      activity: 'Stratholme Live',
      size: 2,
      max: 5,
      leader: 'Corvus',
      color: '#FFF569',
      t: 0,
      h: 0,
      d: 2,
      needs: ['tank', 'heal', 'dps'],
      note: 'Righteous Orb round-robin, LF Tank + Healer + 1 DPS',
      draft: 'Hey! Room for a 60 Tank/Healer for Strat Live orbs?',
      members: [
        { name: 'Corvus', clsKey: 'rogue', cls: 'Rogue', color: '#FFF569', role: 'dps', lvl: 60, leader: true },
        { name: 'Nadia', clsKey: 'mage', cls: 'Mage', color: '#69CCF0', role: 'dps', lvl: 60 }
      ]
    }
  ],
  zh: [
    {
      id: 'dm-n',
      activity: '厄运之槌·北',
      size: 4,
      max: 5,
      leader: '孤舟寒江',
      color: '#C79C6E',
      t: 1,
      h: 0,
      d: 3,
      needs: ['heal'],
      note: '完美贡品队，前门已清，4缺1治疗来就开打',
      draft: '60神牧，人在厄运门口，求组完美贡品！',
      members: [
        { name: '孤舟寒江', clsKey: 'warrior', cls: '战士', color: '#C79C6E', role: 'tank', lvl: 60, leader: true },
        { name: '青崖白鹿', clsKey: 'hunter', cls: '猎人', color: '#ABD473', role: 'dps', lvl: 60 },
        { name: '霜降未央', clsKey: 'mage', cls: '法师', color: '#69CCF0', role: 'dps', lvl: 60 },
        { name: '影袭三千', clsKey: 'rogue', cls: '潜行者', color: '#FFF569', role: 'dps', lvl: 59 }
      ]
    },
    {
      id: 'lbrs',
      activity: '黑石塔下层',
      size: 4,
      max: 5,
      leader: '素笺微墨',
      color: '#FFFFFF',
      t: 0,
      h: 1,
      d: 3,
      needs: ['tank'],
      note: '宝石全通+开门任务，急缺强力坦克，门口术士可拉',
      draft: '60防战，熟悉路线有经验，可立刻进本拉怪。',
      members: [
        { name: '素笺微墨', clsKey: 'priest', cls: '牧师', color: '#FFFFFF', role: 'heal', lvl: 60, leader: true },
        { name: '暗火流年', clsKey: 'warlock', cls: '术士', color: '#9482C9', role: 'dps', lvl: 60 },
        { name: '清风徐来', clsKey: 'mage', cls: '法师', color: '#69CCF0', role: 'dps', lvl: 60 },
        { name: '南山牧歌', clsKey: 'hunter', cls: '猎人', color: '#ABD473', role: 'dps', lvl: 58 }
      ]
    },
    {
      id: 'dm-e',
      activity: '厄运之槌·东',
      size: 4,
      max: 5,
      leader: '老熊喝茶',
      color: '#FF7D0A',
      t: 1,
      h: 1,
      d: 2,
      needs: ['dps'],
      note: '跳怪速刷+挖富瑟，4缺1远程输出，不黑不毛',
      draft: '60冰法带大水，求组厄运东速刷！',
      members: [
        { name: '老熊喝茶', clsKey: 'druid', cls: '德鲁伊', color: '#FF7D0A', role: 'tank', lvl: 60, leader: true },
        { name: '暮雨潇潇', clsKey: 'shaman', cls: '萨满祭司', color: '#0070DE', role: 'heal', lvl: 60 },
        { name: '烬羽长风', clsKey: 'warlock', cls: '术士', color: '#9482C9', role: 'dps', lvl: 60 },
        { name: '浅夏星辰', clsKey: 'mage', cls: '法师', color: '#69CCF0', role: 'dps', lvl: 59 }
      ]
    },
    {
      id: 'strat-l',
      activity: '血色斯坦索姆',
      size: 2,
      max: 5,
      leader: '断刃听风',
      color: '#FFF569',
      t: 0,
      h: 0,
      d: 2,
      needs: ['tank', 'heal', 'dps'],
      note: '正义宝珠一需多贪，来坦克、治疗和1输出，随时出发',
      draft: '你好，60级坦克/治疗求组血色斯坦索姆宝珠队。',
      members: [
        { name: '断刃听风', clsKey: 'rogue', cls: '潜行者', color: '#FFF569', role: 'dps', lvl: 60, leader: true },
        { name: '云起龙骧', clsKey: 'mage', cls: '法师', color: '#69CCF0', role: 'dps', lvl: 60 }
      ]
    }
  ]
};

const GROUPS = {
  scholo: [
    { id: 's1', extra: '', size: 4, max: 5, leader: { en: 'Northwind', zh: '北境旅人' }, color: '#C79C6E', t: 1, h: 0, d: 3, featured: true, note: { en: 'LF1M Healer, at stone, quick full run', zh: '来个治疗，门口集合，打完再来一趟' } },
    { id: 's2', extra: '+1', size: 3, max: 5, leader: { en: 'Pinecrest', zh: '松林间' }, color: '#FF7D0A', t: 1, h: 1, d: 1, note: { en: 'Quest run + Gandling, need 2 DPS', zh: '任务队，院长和小怪都打，等两个输出' } },
    { id: 's3', extra: '', size: 4, max: 5, leader: { en: 'Frostmoon', zh: '霜月' }, color: '#69CCF0', t: 0, h: 1, d: 3, note: { en: 'LF Tank, key ready, summon at door', zh: '缺坦克，钥匙已备好，门口可拉' } },
    { id: 's4', extra: '', size: 2, max: 5, leader: { en: 'Dawnbell', zh: '晨钟' }, color: '#F58CBA', t: 1, h: 1, d: 0, note: { en: 'Full clear, ranged & melee welcome', zh: '全通，来远程和近战，装备随便' } },
    { id: 's5', extra: '', size: 4, max: 5, leader: { en: 'Sundown', zh: '长河落日' }, color: '#FFF569', t: 1, h: 1, d: 2, note: { en: 'Last spot, LF Mage for water & port', zh: '最后一位，来个法师开门做水' } },
    { id: 's6', extra: '+2', size: 3, max: 5, leader: { en: 'Tangerine', zh: '橘子汽水' }, color: '#FFFFFF', t: 0, h: 1, d: 2, note: { en: 'Chill quest run, no rush', zh: '练级做任务，慢慢打，不赶时间' } }
  ],
  strat: [
    { id: 'st1', extra: '', size: 4, max: 5, leader: { en: 'Ashwarden', zh: '灰烬守卫' }, color: '#C79C6E', t: 1, h: 0, d: 3, featured: true, note: { en: 'UD Baron 45m run — LF1M Healer', zh: '亡灵区 45 分钟速通，4 缺 1 治疗' } },
    { id: 'st2', extra: '', size: 4, max: 5, leader: { en: 'Vespera', zh: '暮色回廊' }, color: '#9482C9', t: 0, h: 1, d: 3, note: { en: 'Live side orb run, LF geared Tank', zh: '血色区宝珠队，缺强力坦克，随时开拉' } },
    { id: 'st3', extra: '+1', size: 3, max: 5, leader: { en: 'Bramble', zh: '风吹麦浪' }, color: '#ABD473', t: 1, h: 1, d: 1, note: { en: 'Live + UD quests, need 2 DPS', zh: '前后门任务全清，来两个输出' } },
    { id: 'st4', extra: '', size: 3, max: 5, leader: { en: 'Solstice', zh: '白露' }, color: '#FFFFFF', t: 0, h: 1, d: 2, note: { en: 'UD farm, LF Tank + 1 DPS', zh: '刷瑞文戴尔，缺坦克和一名输出' } },
    { id: 'st5', extra: '', size: 4, max: 5, leader: { en: 'Kestrel', zh: '远山' }, color: '#FF7D0A', t: 1, h: 1, d: 2, note: { en: 'Last spot DPS, everyone at East Gate', zh: '差一输出，人齐东门直接进本' } }
  ],
  brd: [
    { id: 'b1', extra: '', size: 4, max: 5, leader: { en: 'Ironforge', zh: '铁炉老兵' }, color: '#C79C6E', t: 1, h: 0, d: 3, featured: true, note: { en: 'Arena + Anger + Golem, LF1M Heal', zh: '竞技场+将军+傀儡，4 缺 1 治疗' } },
    { id: 'b2', extra: '', size: 4, max: 5, leader: { en: 'Cinder', zh: '青石巷' }, color: '#69CCF0', t: 0, h: 1, d: 3, note: { en: 'Emperor + Princess save, LF Tank', zh: '大帝救公主全通，急缺坦克' } },
    { id: 'b3', extra: '+1', size: 3, max: 5, leader: { en: 'Mirella', zh: '月下微光' }, color: '#0070DE', t: 1, h: 1, d: 1, note: { en: 'Jailbreak quest chain, need 2 DPS', zh: '黑石深渊越狱任务线，来两输出' } },
    { id: 'b4', extra: '', size: 2, max: 5, leader: { en: 'Thorne', zh: '山风' }, color: '#FFF569', t: 0, h: 0, d: 2, note: { en: 'Lava jump Emp run, LF Tank + Heal', zh: '跳火速刷大帝，来坦来奶' } }
  ]
};

const PLAYERS = [
  { id: 'p1', name: { en: 'Lyralei', zh: '星语' }, clsKey: 'priest', cls: { en: 'Priest', zh: '牧师' }, color: '#FFFFFF', role: 'heal', roleLabel: { en: 'Healer', zh: '治疗' }, lvl: '60', note: { en: 'Pre-bis Holy Priest, ready to fly', zh: '神圣牧师蓝满，随时可飞本' } },
  { id: 'p2', name: { en: 'Grimhold', zh: '铁壁' }, clsKey: 'warrior', cls: { en: 'Warrior', zh: '战士' }, color: '#C79C6E', role: 'tank', roleLabel: { en: 'Tank', zh: '坦克' }, lvl: '60', note: { en: 'Prot tank, have Scholo & Strat keys', zh: '防战有通灵和斯坦索姆钥匙' } },
  { id: 'p3', name: { en: 'Aurelia', zh: '晴雪' }, clsKey: 'mage', cls: { en: 'Mage', zh: '法师' }, color: '#69CCF0', role: 'dps', roleLabel: { en: 'DPS', zh: '输出' }, lvl: '60', note: { en: 'Frost Mage, 55 water & portals', zh: '冰法带大水，可开门，求组速通' } },
  { id: 'p4', name: { en: 'Thornpaw', zh: '林风' }, clsKey: 'druid', cls: { en: 'Druid', zh: '德鲁伊' }, color: '#FF7D0A', role: 'heal', roleLabel: { en: 'Healer', zh: '治疗' }, lvl: '59', note: { en: 'Resto/Feral flex, chill runs', zh: '奶德可双修补位，态度好' } },
  { id: 'p5', name: { en: 'Vexen', zh: '夜枭' }, clsKey: 'rogue', cls: { en: 'Rogue', zh: '潜行者' }, color: '#FFF569', role: 'dps', roleLabel: { en: 'DPS', zh: '输出' }, lvl: '60', note: { en: 'Combat swords, lockpicking 300', zh: '战斗剑贼，开锁满级，随时进组' } }
];

const state = {
  lang: document.documentElement.lang === 'zh-CN' ? 'zh' : 'en',
  tab: 'groups',
  dungeon: 'scholo',
  tank: 'any',
  heal: 'any',
  whispered: new Set(),
  invited: new Set(),
  toast: '',
  stage: {
    feature: 'roles',
    tank: 'any',
    heal: 'any',
    selectedId: 'dm-n',
    whisperId: null,
    chatCustomEdited: false,
    chatRemind: false
  }
};

document.getElementById('tank-filter-icon').innerHTML = ROLE_MEDALLION.tank;
document.getElementById('heal-filter-icon').innerHTML = ROLE_MEDALLION.heal;
document.getElementById('stage-tank-icon').innerHTML = ROLE_MEDALLION.tank;
document.getElementById('stage-heal-icon').innerHTML = ROLE_MEDALLION.heal;

const SORT_SVG = `<svg width="8" height="10" viewBox="0 0 8 10" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round" style="opacity:.75"><path d="M1.5 3.6L4 1.2l2.5 2.4M1.5 6.4L4 8.8l2.5-2.4"/></svg>`;

const tickerTrack = document.getElementById('ticker-track');
const tickerLoop = document.createElement('div');
tickerLoop.className = 'ticker-loop';
tickerTrack.append(tickerLoop);

function fillTicker() {
  const width = tickerLoop.getBoundingClientRect().width;
  if (!width) return;
  // Keep a full extra cycle beyond the viewport. Animate the track by one cycle.
  const count = Math.ceil(tickerTrack.parentElement.getBoundingClientRect().width / width) + 1;
  tickerTrack.style.setProperty('--cycle-offset', `-${width}px`);
  while (tickerTrack.childElementCount < count) tickerTrack.append(tickerLoop.cloneNode(true));
  while (tickerTrack.childElementCount > count) tickerTrack.lastElementChild.remove();
}

if (typeof ResizeObserver !== 'undefined') {
  const observer = new ResizeObserver(fillTicker);
  observer.observe(tickerTrack.parentElement);
  observer.observe(tickerLoop);
} else {
  window.addEventListener('resize', fillTicker);
  document.fonts?.ready.then(fillTicker);
}

function renderTicker(items) {
  tickerTrack.replaceChildren(tickerLoop);
  tickerLoop.innerHTML = items
    .map(item => `<span>${item}</span><span class="ticker-star">✦</span>`)
    .join('');
  fillTicker();
}

function renderAddon() {
  const t = I18N[state.lang];
  document.getElementById('addon-title').textContent = t.addonTitle;
  document.getElementById('tab-groups').textContent = t.tabGroups;
  document.getElementById('tab-players').textContent = t.tabPlayers;
  document.getElementById('btn-create-label').textContent = t.btnCreate;
  document.getElementById('refresh-label').textContent = t.refresh;
  document.getElementById('foot-right').textContent = t.footRight;

  const sel = document.getElementById('dungeon-select');
  for (const opt of sel.options) opt.textContent = t.dungeons[opt.value];

  document.querySelectorAll('[data-filter="tank"] .seg-btn').forEach((b, i) => {
    b.textContent = t.tankFilter[i];
    b.classList.toggle('active', b.dataset.val === state.tank);
  });
  document.querySelectorAll('[data-filter="heal"] .seg-btn').forEach((b, i) => {
    b.textContent = t.healFilter[i];
    b.classList.toggle('active', b.dataset.val === state.heal);
  });

  const showRoleFilters = state.tab === 'groups';
  document.getElementById('toolbar-vdiv').style.display = showRoleFilters ? 'block' : 'none';
  document.getElementById('tank-filter-wrap').style.display = showRoleFilters ? 'inline-flex' : 'none';
  document.getElementById('heal-filter-wrap').style.display = showRoleFilters ? 'inline-flex' : 'none';

  const colsEl = document.getElementById('addon-cols');
  const rowsEl = document.getElementById('addon-rows');
  const footLeft = document.getElementById('foot-left');

  if (state.tab === 'groups') {
    colsEl.className = 'addon-cols';
    colsEl.innerHTML = t.colsGroups.map((c, i) => {
      if (i === 1) return `<span class="col-sort">${c}${SORT_SVG}</span>`;
      return `<span class="${i === 5 ? 'col-right' : ''}">${c}</span>`;
    }).join('');

    const list = GROUPS[state.dungeon].filter(g => {
      if (state.tank === 'none' && g.t > 0) return false;
      if (state.tank === 'has' && g.t === 0) return false;
      if (state.heal === 'none' && g.h > 0) return false;
      if (state.heal === 'has' && g.h === 0) return false;
      return true;
    });

    if (!list.length) {
      rowsEl.innerHTML = `
        <div class="empty-state">
          <img class="empty-horn" src="${HORN_SRC}" alt="">
          <span>${t.empty}</span>
          <button class="empty-reset" type="button" id="btn-reset-filters">${t.resetBtn}</button>
        </div>
      `;
    } else {
      rowsEl.innerHTML = list.map(g => {
        const isSent = state.whispered.has(g.id);
        const curSize = isSent ? Math.min(g.max, g.size + 1) : g.size;
        const dName = t.dungeons[state.dungeon];
        return `
          <div class="row ${g.featured && !isSent ? 'featured' : ''} ${isSent ? 'whispered' : ''}">
            <div class="cell-act">${dName}${g.extra ? `<span class="extra">${g.extra}</span>` : ''}</div>
            <div class="cell-size ${curSize >= g.max ? 'full' : ''}">${curSize}/${g.max}</div>
            <div class="cell-leader" style="color:${g.color}">${g.leader[state.lang]}</div>
            <div class="cell-roles">
              <span class="role-pair ${g.t === 0 ? 'zero' : ''}">${g.t}${ROLE_MEDALLION.tank}</span>
              <span class="role-pair ${g.h === 0 ? 'zero' : ''}">${g.h}${ROLE_MEDALLION.heal}</span>
              <span class="role-pair ${g.d === 0 ? 'zero' : ''}">${g.d}${ROLE_MEDALLION.dps}</span>
            </div>
            <div class="cell-note">${g.note[state.lang]}</div>
            <button class="whisper-btn" type="button" data-whisper="${g.id}">${isSent ? t.whispered : t.whisper}</button>
          </div>
        `;
      }).join('');
    }

    footLeft.innerHTML = state.toast
      ? `<span class="toast-text"><span class="toast-dot"></span>${state.toast}</span>`
      : t.countFn(list.length);
  } else {
    colsEl.className = 'addon-cols players-mode';
    colsEl.innerHTML = t.colsPlayers.map((c, i) => `<span class="${i === 5 ? 'col-right' : ''}">${c}</span>`).join('');

    rowsEl.innerHTML = PLAYERS.map((p, idx) => {
      const isInv = state.invited.has(p.id);
      return `
        <div class="row players-mode ${idx === 0 && !isInv ? 'featured' : ''} ${isInv ? 'whispered' : ''}">
          <div class="cell-leader" style="color:${p.color}">${p.name[state.lang]}</div>
          <div class="class-cell" style="color:${p.color}">${CLASS_ICON[p.clsKey]}<span>${p.cls[state.lang]}</span></div>
          <div class="role-tag">${ROLE_MEDALLION[p.role]}${p.roleLabel[state.lang]}</div>
          <div class="cell-size">${p.lvl}</div>
          <div class="cell-note">${p.note[state.lang]}</div>
          <button class="whisper-btn" type="button" data-invite="${p.id}">${isInv ? t.invited : t.invite}</button>
        </div>
      `;
    }).join('');

    footLeft.innerHTML = state.toast
      ? `<span class="toast-text"><span class="toast-dot"></span>${state.toast}</span>`
      : t.countFn(PLAYERS.length);
  }
}

function getStageFiltered() {
  const list = STAGE_GROUPS[state.lang];
  return list.filter(g => {
    if (state.stage.tank === 'none' && g.t > 0) return false;
    if (state.stage.tank === 'has' && g.t === 0) return false;
    if (state.stage.heal === 'none' && g.h > 0) return false;
    if (state.stage.heal === 'has' && g.h === 0) return false;
    return true;
  });
}

function renderStage(animateRoster) {
  const t = I18N[state.lang];
  const st = state.stage;
  const allGroups = STAGE_GROUPS[state.lang];
  const filtered = getStageFiltered();

  if (!filtered.some(g => g.id === st.selectedId)) {
    st.selectedId = filtered[0] ? filtered[0].id : null;
  }
  if (st.whisperId && !filtered.some(g => g.id === st.whisperId)) {
    st.whisperId = null;
    st.chatCustomEdited = false;
    st.chatRemind = false;
  }

  /* Sync left navigation tabs */
  const closeup = document.getElementById('stage-closeup');
  closeup.dataset.activeFeature = st.feature;
  closeup.setAttribute('aria-labelledby', `stage-tab-${st.feature}`);

  document.querySelectorAll('[data-stage-feature]').forEach(btn => {
    const isActive = btn.dataset.stageFeature === st.feature;
    btn.classList.toggle('active', isActive);
    btn.setAttribute('aria-selected', String(isActive));
    btn.tabIndex = isActive ? 0 : -1;
  });

  /* Sync magnified role filters */
  document.querySelectorAll('[data-stage-filter="tank"] .stage-seg-btn').forEach((b, i) => {
    b.textContent = t.tankFilter[i];
    const active = b.dataset.val === st.tank;
    b.classList.toggle('active', active);
    b.setAttribute('aria-pressed', String(active));
  });
  document.querySelectorAll('[data-stage-filter="heal"] .stage-seg-btn').forEach((b, i) => {
    b.textContent = t.healFilter[i];
    const active = b.dataset.val === st.heal;
    b.classList.toggle('active', active);
    b.setAttribute('aria-pressed', String(active));
  });

  document.getElementById('stage-match-count').textContent = t.stageCountFn(filtered.length, allGroups.length);
  const resetBtn = document.getElementById('stage-filter-reset');
  resetBtn.textContent = t.stageReset;
  resetBtn.hidden = st.tank === 'any' && st.heal === 'any';

  /* Render filtered magnified listing rows */
  const rowsEl = document.getElementById('stage-rows');
  rowsEl.innerHTML = filtered.map(g => {
    const isSelected = g.id === st.selectedId;
    const isPreviewing = g.id === st.whisperId;
    return `
      <div class="stage-row ${isSelected ? 'selected' : ''} ${isPreviewing ? 'previewing' : ''}">
        <button class="stage-row-select" type="button" data-stage-select="${g.id}" aria-pressed="${isSelected}">
          <span class="stage-act">${g.activity}</span>
          <span class="stage-size ${g.size === g.max - 1 ? 'almost' : ''}">${g.size}/${g.max}</span>
          <span class="stage-leader" style="color:${g.color}">${g.leader}</span>
          <span class="stage-roles">
            <span class="role-pair ${g.t === 0 ? 'zero' : ''}">${g.t}${ROLE_MEDALLION.tank}</span>
            <span class="role-pair ${g.h === 0 ? 'zero' : ''}">${g.h}${ROLE_MEDALLION.heal}</span>
            <span class="role-pair ${g.d === 0 ? 'zero' : ''}">${g.d}${ROLE_MEDALLION.dps}</span>
          </span>
          <span class="stage-note">${g.note}</span>
        </button>
        <button class="stage-whisper-btn" type="button" data-stage-whisper="${g.id}" aria-pressed="${isPreviewing}">
          ${isPreviewing ? t.stageWhisperOpen : t.stageWhisperBtn}
        </button>
      </div>
    `;
  }).join('');

  /* Render 5-slot Party Class & Role Composition Inspector */
  const rosterEl = document.getElementById('stage-roster-panel');
  const activeGroup = filtered.find(g => g.id === st.selectedId) || filtered[0];
  if (activeGroup) {
    document.getElementById('stage-chat-recipient').textContent = activeGroup.leader;
    const needsHtml = activeGroup.needs
      .map(r => `${ROLE_MEDALLION[r]}<span>${t.stageRoleNames[r]}</span>`)
      .join('<span style="opacity:.45">·</span>');

    const filledSlots = activeGroup.members.map(m => `
      <div class="stage-slot filled" style="--cls-color:${m.color}">
        <div class="stage-slot-top">
          ${CLASS_ICON[m.clsKey] || ''}
          <span class="stage-slot-name" style="color:${m.color}">${m.name}</span>
          ${m.leader ? '<span class="stage-slot-crown" title="Leader" aria-hidden="true">★</span>' : ''}
        </div>
        <div class="stage-slot-meta">
          ${ROLE_MEDALLION[m.role]}
          <span>${t.stageRoleNames[m.role]} · ${m.cls} ${m.lvl}</span>
        </div>
      </div>
    `);

    const openSlots = activeGroup.needs.map(role => `
      <div class="stage-slot open">
        <span class="stage-slot-open-label">${t.stageOpenSlot}</span>
        <span class="stage-slot-open-role">${ROLE_MEDALLION[role]}<span>${t.stageRoleNames[role]}</span></span>
      </div>
    `);

    rosterEl.innerHTML = `
      <div class="${animateRoster ? 'stage-roster-anim' : ''}">
        <div class="stage-roster-head">
          <div class="stage-roster-title-wrap">
            <span class="stage-roster-kicker">${t.stageRosterKicker}</span>
            <span class="stage-roster-name">${activeGroup.activity} · <span style="color:${activeGroup.color}">${activeGroup.leader}</span> (${activeGroup.size}/${activeGroup.max})</span>
          </div>
          <span class="stage-need-pill"><span>${t.stageNeedLabel}:</span> ${needsHtml}</span>
        </div>
        <p class="stage-roster-note">${activeGroup.note}</p>
        <div class="stage-slots" style="margin-top:8px">
          ${filledSlots.join('')}${openSlots.join('')}
        </div>
      </div>
    `;
  }

  /* Render Native WoW Chat Input Bar Preview */
  const chatBar = document.getElementById('stage-chat-bar');
  const chatTarget = document.getElementById('stage-chat-target');
  const chatInput = document.getElementById('stage-chat-input');
  const chatHint = document.getElementById('stage-chat-hint');
  const whisperGroup = st.whisperId ? filtered.find(g => g.id === st.whisperId) : null;

  chatBar.classList.toggle('is-open', Boolean(whisperGroup));
  if (whisperGroup) {
    chatTarget.textContent = t.stageWhisperPrefix(whisperGroup.leader);
    if (!st.chatCustomEdited) {
      chatInput.value = whisperGroup.draft;
    }
    chatHint.textContent = st.chatRemind ? t.stageChatEnterRemind : t.stageChatHint;
    chatHint.classList.toggle('remind', st.chatRemind);
  } else {
    chatHint.textContent = t.stageChatHint;
    chatHint.classList.remove('remind');
  }
}

function setStageFeature(feat, opts = {}) {
  const st = state.stage;
  st.feature = feat;
  if (feat === 'whisper' && !st.whisperId) {
    const filtered = getStageFiltered();
    const target = filtered.find(g => g.id === st.selectedId) || filtered[0];
    if (target) {
      st.selectedId = target.id;
      st.whisperId = target.id;
      st.chatCustomEdited = false;
      st.chatRemind = false;
    }
  }
  renderStage(Boolean(opts.animateRoster));
}

document.addEventListener('click', e => {
  const stageFeatureBtn = e.target.closest('[data-stage-feature]');
  if (stageFeatureBtn) {
    setStageFeature(stageFeatureBtn.dataset.stageFeature, { animateRoster: stageFeatureBtn.dataset.stageFeature === 'roster' });
    return;
  }

  const stageSegBtn = e.target.closest('[data-stage-filter] .stage-seg-btn');
  if (stageSegBtn) {
    const seg = stageSegBtn.closest('[data-stage-filter]');
    state.stage[seg.dataset.stageFilter] = stageSegBtn.dataset.val;
    state.stage.feature = 'roles';
    state.stage.chatRemind = false;
    renderStage(true);
    return;
  }

  if (e.target.closest('#stage-filter-reset')) {
    state.stage.tank = 'any';
    state.stage.heal = 'any';
    state.stage.feature = 'roles';
    state.stage.chatRemind = false;
    renderStage(true);
    return;
  }

  const stageSelectBtn = e.target.closest('[data-stage-select]');
  if (stageSelectBtn) {
    const id = stageSelectBtn.dataset.stageSelect;
    state.stage.selectedId = id;
    state.stage.feature = 'roster';
    state.stage.chatRemind = false;
    renderStage(true);
    return;
  }

  const stageWhisperBtn = e.target.closest('[data-stage-whisper]');
  if (stageWhisperBtn) {
    const id = stageWhisperBtn.dataset.stageWhisper;
    state.stage.selectedId = id;
    if (state.stage.whisperId === id) {
      state.stage.whisperId = null;
      state.stage.chatCustomEdited = false;
      state.stage.chatRemind = false;
      renderStage(false);
    } else {
      state.stage.whisperId = id;
      state.stage.feature = 'whisper';
      state.stage.chatCustomEdited = false;
      state.stage.chatRemind = false;
      renderStage(true);
      const input = document.getElementById('stage-chat-input');
      if (input) input.focus({ preventScroll: true });
    }
    return;
  }

  if (e.target.closest('#stage-chat-try')) {
    setStageFeature('whisper', { animateRoster: false });
    const input = document.getElementById('stage-chat-input');
    if (input) input.focus({ preventScroll: true });
    return;
  }

  if (e.target.closest('#stage-chat-close')) {
    state.stage.whisperId = null;
    state.stage.chatCustomEdited = false;
    state.stage.chatRemind = false;
    renderStage(false);
    return;
  }

  const faqBtn = e.target.closest('[data-faq]');
  if (faqBtn) {
    const open = faqBtn.closest('.faq-item').classList.toggle('open');
    faqBtn.setAttribute('aria-expanded', String(open));
    return;
  }

});

/* Keyboard navigation for left feature tablist */
const stageNavEl = document.getElementById('stage-nav');
stageNavEl.addEventListener('keydown', e => {
  const tabs = Array.from(stageNavEl.querySelectorAll('[data-stage-feature]'));
  const curIdx = tabs.indexOf(document.activeElement);
  if (curIdx < 0) return;
  let nextIdx = curIdx;
  if (e.key === 'ArrowDown' || e.key === 'ArrowRight') nextIdx = (curIdx + 1) % tabs.length;
  else if (e.key === 'ArrowUp' || e.key === 'ArrowLeft') nextIdx = (curIdx - 1 + tabs.length) % tabs.length;
  else if (e.key === 'Home') nextIdx = 0;
  else if (e.key === 'End') nextIdx = tabs.length - 1;
  else return;
  e.preventDefault();
  const nextTab = tabs[nextIdx];
  setStageFeature(nextTab.dataset.stageFeature, { animateRoster: nextTab.dataset.stageFeature === 'roster' });
  nextTab.focus();
});

/* Chat input preview honest keyboard handling (never pretends to send) */
const stageChatInputEl = document.getElementById('stage-chat-input');
stageChatInputEl.addEventListener('input', () => {
  state.stage.chatCustomEdited = true;
  state.stage.chatRemind = false;
});
stageChatInputEl.addEventListener('keydown', e => {
  if (e.key === 'Enter') {
    e.preventDefault();
    state.stage.chatRemind = true;
    renderStage(false);
  } else if (e.key === 'Escape') {
    e.preventDefault();
    state.stage.whisperId = null;
    state.stage.chatCustomEdited = false;
    state.stage.chatRemind = false;
    renderStage(false);
  }
});

/* Copy /rally command */
document.getElementById('copy-cmd-btn').addEventListener('click', async e => {
  const btn = e.currentTarget;
  try {
    if (navigator.clipboard) await navigator.clipboard.writeText('/rally');
  } catch (_) {}
  btn.textContent = I18N[state.lang].copiedCmd;
  setTimeout(() => { btn.textContent = I18N[state.lang].copyCmd; }, 1800);
});

// Keep campaign parameters and the current section when changing languages.
document.querySelectorAll('.lang-btn').forEach(link => {
  link.addEventListener('click', () => {
    link.search = location.search;
    link.hash = location.hash;
  });
});

/* Mobile nav drawer */
const menuToggle = document.getElementById('menu-toggle');
const mobileDrawer = document.getElementById('mobile-drawer');
menuToggle.addEventListener('click', () => {
  const open = mobileDrawer.classList.toggle('open');
  menuToggle.setAttribute('aria-expanded', String(open));
});
mobileDrawer.querySelectorAll('a').forEach(a => {
  a.addEventListener('click', () => {
    mobileDrawer.classList.remove('open');
    menuToggle.setAttribute('aria-expanded', 'false');
  });
});

/* Scroll-spy active anchor highlighting */
const navAnchors = Array.from(document.querySelectorAll('.nav-links .nav-link'));
const spySections = navAnchors
  .map(a => document.querySelector(a.getAttribute('href')))
  .filter(Boolean);

if ('IntersectionObserver' in window) {
  const obs = new IntersectionObserver(entries => {
    entries.forEach(entry => {
      if (!entry.isIntersecting) return;
      const id = `#${entry.target.id}`;
      navAnchors.forEach(a => a.classList.toggle('active', a.getAttribute('href') === id));
    });
  }, { rootMargin: '-28% 0px -62% 0px', threshold: 0 });
  spySections.forEach(sec => obs.observe(sec));
}

/* Interactive Hero Addon Events */
document.querySelectorAll('.addon-tab').forEach(tab => {
  tab.addEventListener('click', () => {
    state.tab = tab.dataset.tab;
    state.toast = '';
    document.querySelectorAll('.addon-tab').forEach(t => t.classList.toggle('active', t.dataset.tab === state.tab));
    renderAddon();
  });
});

document.getElementById('dungeon-select').addEventListener('change', e => {
  state.dungeon = e.target.value;
  state.toast = '';
  renderAddon();
});

document.querySelectorAll('.seg').forEach(seg => {
  seg.addEventListener('click', e => {
    const btn = e.target.closest('.seg-btn');
    if (!btn) return;
    state[seg.dataset.filter] = btn.dataset.val;
    state.toast = '';
    renderAddon();
  });
});

document.getElementById('btn-refresh').addEventListener('click', e => {
  const btn = e.currentTarget;
  btn.classList.remove('spinning');
  void btn.offsetWidth;
  btn.classList.add('spinning');
  state.toast = '';
  renderAddon();
});

document.getElementById('btn-create').addEventListener('click', () => {
  state.toast = I18N[state.lang].toastCreate;
  renderAddon();
});

document.getElementById('addon-rows').addEventListener('click', e => {
  if (e.target.closest('#btn-reset-filters')) {
    state.tank = 'any';
    state.heal = 'any';
    state.toast = '';
    renderAddon();
    return;
  }
  const wBtn = e.target.closest('[data-whisper]');
  if (wBtn) {
    const id = wBtn.dataset.whisper;
    const g = GROUPS[state.dungeon].find(x => x.id === id);
    if (state.whispered.has(id)) {
      state.whispered.delete(id);
      state.toast = '';
    } else {
      state.whispered.add(id);
      state.toast = I18N[state.lang].toastWhisper(g.leader[state.lang], I18N[state.lang].dungeons[state.dungeon]);
    }
    renderAddon();
    return;
  }
  const iBtn = e.target.closest('[data-invite]');
  if (iBtn) {
    const id = iBtn.dataset.invite;
    const p = PLAYERS.find(x => x.id === id);
    if (state.invited.has(id)) {
      state.invited.delete(id);
      state.toast = '';
    } else {
      state.invited.add(id);
      state.toast = I18N[state.lang].toastInvite(p.name[state.lang]);
    }
    renderAddon();
  }
});

/* Subtle 3-layer Hero Editorial Parallax */
if (!window.matchMedia('(prefers-reduced-motion: reduce)').matches) {
  const heroEl = document.querySelector('.hero');
  let tx = 0, ty = 0, cx = 0, cy = 0;
  heroEl.addEventListener('pointermove', e => {
    const r = heroEl.getBoundingClientRect();
    tx = ((e.clientX - r.left) / r.width - 0.5) * 2;
    ty = ((e.clientY - r.top) / r.height - 0.5) * 2;
  });
  heroEl.addEventListener('pointerleave', () => { tx = 0; ty = 0; });
  (function tick() {
    cx += (tx - cx) * 0.06;
    cy += (ty - cy) * 0.06;
    heroEl.style.setProperty('--px-type', `${(-cx * 6).toFixed(2)}px`);
    heroEl.style.setProperty('--py-type', `${(-cy * 4).toFixed(2)}px`);
    heroEl.style.setProperty('--px-slash', `${(cx * 10).toFixed(2)}px`);
    heroEl.style.setProperty('--py-slash', `${(cy * 6).toFixed(2)}px`);
    heroEl.style.setProperty('--px-art', `${(cx * 12).toFixed(2)}px`);
    heroEl.style.setProperty('--py-art', `${(cy * 5).toFixed(2)}px`);
    requestAnimationFrame(tick);
  })();
}

renderTicker(I18N[state.lang].tickerItems);
renderStage(false);
renderAddon();
