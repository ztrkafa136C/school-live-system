import React, { useEffect, useRef } from 'react';
import videojs from 'video.js';
import 'video.js/dist/video-js.css';
import type Player from 'video.js/dist/types/player';

interface LivePlayerProps {
  streamUrl: string;
  autoplay?: boolean;
  controls?: boolean;
  width?: string | number;
  height?: string | number;
  onReady?: (player: Player) => void;
}

const LivePlayer: React.FC<LivePlayerProps> = ({
  streamUrl,
  autoplay = true,
  controls = true,
  width = '100%',
  height = 'auto',
  onReady
}) => {
  const videoRef = useRef<HTMLVideoElement | null>(null);
  const playerRef = useRef<Player | null>(null);

  useEffect(() => {
    if (!videoRef.current) return;

    const videoElement = videoRef.current;
    
    // 初始化播放器
    const player = videojs(videoElement, {
      autoplay,
      controls,
      responsive: true,
      fluid: true,
      sources: [{
        src: streamUrl,
        type: 'application/x-mpegURL' // HLS格式
      }]
    });

    playerRef.current = player;
    
    // 调用onReady回调
    if (onReady) {
      onReady(player);
    }

    // 组件卸载时销毁播放器
    return () => {
      if (playerRef.current) {
        playerRef.current.dispose();
        playerRef.current = null;
      }
    };
  }, [streamUrl, autoplay, controls, onReady]);

  return (
    <div data-vjs-player style={{ width, height }}>
      <video
        ref={videoRef}
        className="video-js vjs-big-play-centered"
      />
    </div>
  );
};

export default LivePlayer;