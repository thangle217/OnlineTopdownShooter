import React, { useEffect, useRef, useState } from 'react';
import heroArt from './art/outpost-hero.webp';
import heroArtSmall from './art/outpost-hero-small.webp';
import mapArt from './art/outpost-aerial.webp';
import gameplay from './outpost.jpg';
import './landing.css';

const locations = [
  { name: 'Căn cứ Xanh', detail: 'Điểm xuất phát và nơi nộp cờ của đội Xanh.', x: '24%', y: '59%', team: 'blue' },
  { name: 'Cầu trung tâm', detail: 'Nhịp cầu bắc qua kênh nối hai bờ Outpost.', x: '50%', y: '51%', team: 'bridge' },
  { name: 'Căn cứ Đỏ', detail: 'Nơi đội Đỏ giữ lá cờ bạn cần mang về.', x: '77%', y: '45%', team: 'red' },
];

const objectives = [
  ['Tìm cờ đội Đỏ', 'Dùng WASD để di chuyển và nhìn minimap để định hướng. Nhấn F khi tới gần cờ.'],
  ['Mang cờ về', 'Quay về căn cứ Xanh. Nếu cần thả cờ giữa đường, nhấn G.'],
  ['Nộp cờ ghi điểm', 'Đứng trong vòng nộp của đội Xanh và giữ F trong 5 giây.'],
];

function ScrollText({ as: Element, children }) {
  const lines = Array.isArray(children) ? children : [children];
  const wordsByLine = lines.map(line => line.split(' '));
  const wordCount = wordsByLine.reduce((count, words) => count + words.length, 0);
  const stagger = wordCount > 1 ? .72 / (wordCount - 1) : 0;
  let wordIndex = 0;

  return <Element data-scroll-text>{wordsByLine.map((words, lineIndex) =>
    <React.Fragment key={lineIndex}>
      {lineIndex > 0 && <br />}
      {words.map((word, index) => <React.Fragment key={index}>
        {index > 0 && ' '}
        <span className="scroll-word" style={{ '--word-start': wordIndex++ * stagger }}>{word}</span>
      </React.Fragment>)}
    </React.Fragment>
  )}</Element>;
}

function OutpostMap({ scene }) {
  const [selected, setSelected] = useState(1);
  const location = locations[selected];

  function tilt(event) {
    if (event.pointerType !== 'mouse') return;
    const stage = event.currentTarget;
    const rect = stage.getBoundingClientRect();
    stage.style.setProperty('--pointer-x', (event.clientX - rect.left) / rect.width - .5);
    stage.style.setProperty('--pointer-y', (event.clientY - rect.top) / rect.height - .5);
  }

  function resetTilt(event) {
    event.currentTarget.style.removeProperty('--pointer-x');
    event.currentTarget.style.removeProperty('--pointer-y');
  }

  return <figure className="outpost-map">
    <div className="map-stage" ref={scene} onPointerMove={tilt} onPointerLeave={resetTilt}>
      <div className="map-plane">
        <img src={mapArt} alt="Minh họa Outpost nhìn từ trên cao, có hai khu căn cứ nối qua một con kênh." loading="lazy" width="1672" height="941" />
        <div className="map-grid" aria-hidden="true" />
        {locations.map(({ name, x, y, team }, index) => <span
          key={team}
          aria-hidden="true"
          className={`map-marker map-marker--${team}${index === selected ? ' map-marker--current' : ''}`}
          style={{ '--marker-x': x, '--marker-y': y }}
        ><span />{name}</span>)}
      </div>
    </div>
    <figcaption className="map-controls">
      <div className="map-tabs" role="group" aria-label="Chọn vị trí ở Outpost">
        {locations.map(({ name, team }, index) => <button
          key={team}
          type="button"
          className={`map-tab map-tab--${team}`}
          aria-pressed={selected === index}
          onClick={() => setSelected(index)}
        ><i aria-hidden="true" />{name}</button>)}
      </div>
      <p aria-live="polite">{location.detail}</p>
    </figcaption>
  </figure>;
}

export default function Landing() {
  const page = useRef(null);
  const hero = useRef(null);
  const map = useRef(null);

  useEffect(() => {
    const media = window.matchMedia('(prefers-reduced-motion: no-preference)');
    const scenes = [hero.current, map.current];
    const reveals = [...page.current.querySelectorAll('[data-reveal]')];
    const textBlocks = [...page.current.querySelectorAll('[data-scroll-text]')];
    let observer;
    let frame = 0;

    function clampProgress(progress) {
      return Math.min(1, Math.max(0, progress));
    }

    function paint() {
      frame = 0;
      const viewport = window.innerHeight;
      const heroBounds = scenes[0].getBoundingClientRect();
      const mapBounds = scenes[1].getBoundingClientRect();
      const heroProgress = clampProgress(-heroBounds.top / heroBounds.height);
      const mapProgress = Math.max(-1, Math.min(1, (viewport / 2 - mapBounds.top - mapBounds.height / 2) / viewport));
      const revealDistance = Math.min(230, viewport * .29);
      const remainingScroll = document.documentElement.scrollHeight - viewport - window.scrollY;
      const endProgress = clampProgress(1 - remainingScroll / revealDistance);
      const textProgress = textBlocks.map(block => {
        const top = block.getBoundingClientRect().top;
        return Math.max(endProgress, clampProgress((viewport * .96 - top) / revealDistance));
      });

      scenes[0].style.setProperty('--hero-progress', heroProgress);
      scenes[1].style.setProperty('--map-progress', mapProgress);
      textBlocks.forEach((block, index) => {
        const progress = textProgress[index].toFixed(3);
        if (block.style.getPropertyValue('--text-progress') !== progress) {
          block.style.setProperty('--text-progress', progress);
        }
      });
    }

    function schedulePaint() {
      if (!frame) frame = window.requestAnimationFrame(paint);
    }

    function stop() {
      window.removeEventListener('scroll', schedulePaint);
      window.removeEventListener('resize', schedulePaint);
      window.cancelAnimationFrame(frame);
      frame = 0;
      observer?.disconnect();
      scenes[0].style.removeProperty('--hero-progress');
      scenes[1].style.removeProperty('--map-progress');
      for (const block of textBlocks) block.style.removeProperty('--text-progress');
    }

    function configure() {
      stop();
      if (!media.matches) return;
      window.addEventListener('scroll', schedulePaint, { passive: true });
      window.addEventListener('resize', schedulePaint);
      schedulePaint();
      if (!('IntersectionObserver' in window)) return;
      observer = new IntersectionObserver(entries => {
        for (const { target, isIntersecting } of entries) {
          if (!isIntersecting) continue;
          target.dataset.revealed = '';
          observer.unobserve(target);
        }
      }, { threshold: .12 });
      for (const element of reveals) observer.observe(element);
    }

    configure();
    media.addEventListener('change', configure);
    return () => {
      stop();
      media.removeEventListener('change', configure);
    };
  }, []);

  return <main ref={page} id="noi-dung" className="landing">
    <section className="cinema" ref={hero} aria-labelledby="game-title">
      <picture className="cinema-art" aria-hidden="true">
        <source media="(max-width: 680px)" srcSet={heroArtSmall} />
        <img src={heroArt} alt="" fetchPriority="high" width="1672" height="941" />
      </picture>
      <div className="cinema-scrim" />
      <div className="wrap cinema-inner">
        <div className="cinema-copy">
          <p className="kicker"><i aria-hidden="true" /> Cướp cờ · Bắn súng góc nhìn từ trên xuống</p>
          <h1 id="game-title"><span>TOPDOWN</span><span>FLAG</span></h1>
          <p className="cinema-intro">Vượt qua Outpost, lấy cờ đội Đỏ và mang về căn cứ Xanh.</p>
          <a className="button cinema-cta" href="/play">Chơi ngay <span aria-hidden="true">→</span></a>
        </div>
        <div className="cinema-caption">
          <a href="#outpost"><span aria-hidden="true">↓</span> Khám phá Outpost</a>
          <p>Outpost <span> / </span> Minh họa bối cảnh</p>
        </div>
      </div>
    </section>
    <section id="outpost" className="territory">
      <div className="wrap">
        <div className="section-intro">
          <div>
            <p className="kicker"><i aria-hidden="true" /> <ScrollText as="span">Bối cảnh</ScrollText></p>
            <ScrollText as="h2">{['Tiền đồn', 'bên kia cầu.']}</ScrollText>
          </div>
          <ScrollText as="p">Outpost nằm hai bên một con kênh. Mỗi đội giữ cờ ở một bờ. Cây cầu giữa tiền đồn nối hai căn cứ và là nơi đường tiến công gặp đường rút về.</ScrollText>
        </div>
        <OutpostMap scene={map} />
      </div>
    </section>
    <section id="cach-choi" className="briefing">
      <div className="wrap briefing-grid">
        <div>
          <p className="kicker"><i aria-hidden="true" /> <ScrollText as="span">Cách chơi</ScrollText></p>
          <ScrollText as="h2">{['Lấy cờ.', 'Đưa về.']}</ScrollText>
          <ol className="objectives">
            {objectives.map(([title, detail]) => <li key={title}>
              <ScrollText as="h3">{title}</ScrollText>
              <ScrollText as="p">{detail}</ScrollText>
            </li>)}
          </ol>
        </div>
        <figure className="gameplay-still" data-reveal>
          <div><img src={gameplay} alt="Một trận TopdownFlag với minimap, hai đội và tỉ số ở phía trên." loading="lazy" width="1440" height="809" /></div>
          <figcaption>Gameplay từ bản demo</figcaption>
        </figure>
      </div>
    </section>
    <section id="cam-hung" className="design-note">
      <div className="wrap section-intro">
        <div>
          <p className="kicker"><i aria-hidden="true" /> <ScrollText as="span">Cảm hứng thiết kế</ScrollText></p>
          <ScrollText as="h2">{['Trận đấu xoay', 'quanh lá cờ.']}</ScrollText>
        </div>
        <div>
          <ScrollText as="p">Góc nhìn từ trên xuống giúp người chơi đọc được lối đi và vật cản. Cướp cờ biến đường trở về thành nửa sau của cuộc rượt đuổi.</ScrollText>
          <a className="button" href="/play">Vào Outpost <span aria-hidden="true">→</span></a>
        </div>
      </div>
    </section>
  </main>;
}
