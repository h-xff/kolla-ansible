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

import time

from selenium import webdriver
from selenium.webdriver.common.by import By
from selenium.webdriver.support.ui import WebDriverWait
from selenium.common.exceptions import TimeoutException

def test_horizon_screenshot(host):

    firefox_options = webdriver.FirefoxOptions()

    driver = webdriver.Remote(
        command_executor='http://localhost:4444/wd/hub',
        options=firefox_options)

    horizon_url = "https://192.0.2.1"

    try:
            driver.get(horizon_url)
            WebDriverWait(driver, 30).until(
                lambda driver: driver.execute_script(
                    'return document.readyState') == 'complete')

            time.sleep(5)

            original_size = driver.get_window_size()
            required_width = driver.execute_script(
                'return document.body.parentNode.scrollWidth')
            required_height = driver.execute_script(
                'return document.body.parentNode.scrollHeight') + 100
            driver.set_window_size(required_width, required_height)

            driver.find_element(By.TAG_NAME, 'body').\
                screenshot("/tmp/screenshots/horizon-main.png")

            driver.set_window_size(
                original_size['width'], original_size['height'])

    except TimeoutException as e:
        raise e
    finally:
        driver.quit()

def test_horizon_login(host):

    firefox_options = webdriver.FirefoxOptions()

    driver = webdriver.Remote(
        command_executor='http://localhost:4444/wd/hub',
        options=firefox_options)

    horizon_url = "https://192.0.2.1"
    logout_url = '/'.join((
                 horizon_url,
                 'auth',
                 'logout',
                 ))

    username = "test"
    password = "test"

    try:
            driver.get(logout_url)
            user_field = driver.find_element(By.ID, 'id_username')
            user_field.send_keys(username)
            pass_field = driver.find_element(By.ID, 'id_password')
            pass_field.send_keys(password)
            button = self.driver.find_element_by_css_selector(
                '.btn-primary')
            button.click()

            original_size = driver.get_window_size()
            required_width = driver.execute_script(
                'return document.body.parentNode.scrollWidth')
            required_height = driver.execute_script(
                'return document.body.parentNode.scrollHeight') + 100
            driver.set_window_size(required_width, required_height)

            driver.find_element(By.TAG_NAME, 'body').\
                screenshot("/tmp/screenshots/horizon-logged-in.png")

            driver.set_window_size(
                original_size['width'], original_size['height'])

    except TimeoutException as e:
        raise e
    finally:
        driver.quit()
