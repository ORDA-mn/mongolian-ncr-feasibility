import React, { FC, useEffect, useState } from 'react';
import { Buffer } from 'buffer';
import './profile.icon.scss';

export interface ProfileIconProps {
  icon: any;
  bg: string;
  name: string;
}
export const isBase64 = (str: string) => {
  if (!str || str === '' || str.trim() === '') {
    return false;
  }
  try {
    const bs = Buffer.from(str, 'base64').toString('base64');
    return bs === str;
  } catch (err) {
    return false;
  }
};

const fallbackLetter = (name: string) => (name ? name.charAt(0).toUpperCase() : 'A');

export const ProfileIcon: FC<ProfileIconProps> = (props: ProfileIconProps) => {
  const { icon, bg, name } = props;
  const [imgFailed, setImgFailed] = useState(false);

  useEffect(() => {
    setImgFailed(false);
  }, [icon]);

  const showImg = !imgFailed && icon;

  return (
    <span className="profile-icon" style={{ backgroundColor: bg }}>
      {showImg ? (
        <img
          alt="profile-icon"
          src={isBase64(icon) ? 'data:image/jpeg;base64,' + icon : icon}
          onError={() => setImgFailed(true)}
        />
      ) : (
        fallbackLetter(name)
      )}
    </span>
  );
};
