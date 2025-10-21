# Copyright 2018 Red Hat, Inc.
#
# Licensed under the Apache License, Version 2.0 (the "License"); you may
# not use this file except in compliance with the License. You may obtain
# a copy of the License at
#
#      http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS, WITHOUT
# WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied. See the
# License for the specific language governing permissions and limitations
# under the License.

import socket
import time

from selenium import webdriver
from selenium.webdriver.common.by import By
from selenium.webdriver.support.ui import WebDriverWait
from selenium.common.exceptions import TimeoutException

def take_screenshots(host, shots):
    """Take screenshots

    host: the testinfra host info of the remote host where selenium is
          running
    shots: a list where each element is a list consisting of

    * (str) URL to screenshot
    * (str) Javascript to execute before shot, None to skip
    * (str) filename.png, will be placed in /var/log/screenshots for collection
    """
    firefox_options = webdriver.FirefoxOptions()

    driver = webdriver.Remote(
        command_executor='http://localhost:4444/wd/hub',
        options=firefox_options)

    try:
        for url, execute, png in shots:
            driver.get(url)
            WebDriverWait(driver, 30).until(
                lambda driver: driver.execute_script(
                    'return document.readyState') == 'complete')

            if execute:
                time.sleep(5)
                driver.execute_script(execute)

            time.sleep(5)

            original_size = driver.get_window_size()
            required_width = driver.execute_script(
                'return document.body.parentNode.scrollWidth')
            required_height = driver.execute_script(
                'return document.body.parentNode.scrollHeight') + 100
            driver.set_window_size(required_width, required_height)

            driver.find_element(By.TAG_NAME, 'body').\
                screenshot("/tmp/%s" % png)

            driver.set_window_size(
                original_size['width'], original_size['height'])

    except TimeoutException as e:
        raise e
    finally:
        driver.quit()

