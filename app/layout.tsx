import type {Metadata, Viewport} from 'next';
import './globals.css';
export const metadata:Metadata={title:'DAY75 · Tu proceso, tu ritmo',description:'Tu espacio personal para cultivar hábitos y acompañarte con amigos.',manifest:'/manifest.webmanifest',appleWebApp:{capable:true,statusBarStyle:'default',title:'DAY75'}};
export const viewport:Viewport={width:'device-width',initialScale:1,themeColor:'#456b55'};
export default function Layout({children}:{children:React.ReactNode}){return <html lang="es"><body>{children}</body></html>}
