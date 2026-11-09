import React from 'react';
import { createRoot } from 'react-dom/client';
import { path } from './constants';
import Launch from './screens/Launch';
import Board from './screens/Board';
import Appointments from './screens/Appointments';
import Case from './screens/Case';
import Patient from './screens/Patient';
import Operations from './screens/Operations';
import Demo from './screens/Demo';

const screens = {
  '/appointments': Appointments,
  '/front-desk': Board,
  '/patient': Patient,
  '/operations': Operations,
  '/demo': Demo,
};
const App = path.startsWith('/work/') ? Case : screens[path] || Launch;
createRoot(document.getElementById('root')).render(<App />);
